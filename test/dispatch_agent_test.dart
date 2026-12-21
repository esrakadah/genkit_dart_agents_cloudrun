import 'dart:convert';
import 'dart:io';

import 'package:genkit/genkit.dart';
import 'package:genkit_dart_agents_cloudrun/genkit_dart_agents_cloudrun.dart';
import 'package:genkit_mcp/genkit_mcp.dart';
import 'package:genkit_middleware/genkit_middleware.dart';
import 'package:test/test.dart';

/// A fake model that calls the tool ending in [toolName] with [toolInput], then answers with whatever the tool
/// returned, so a test sees exactly what reached the model.
Model<dynamic> scriptedModel(
  Genkit ai, {
  required String toolName,
  required Map<String, dynamic> toolInput,
  required void Function(String toolOutput) onToolOutput,
}) => ai.defineModel(
  name: 'fake-dispatcher-$toolName',
  fn: (request, _) async {
    final last = request.messages.last;
    if (last.role == Role.tool) {
      final toolOutput = '${last.content.first.toolResponse?.output}';
      onToolOutput(toolOutput);
      final answer = {
        'answer': toolOutput,
        'orderIds': [toolInput['orderId']],
      };
      return ModelResponse(
        finishReason: FinishReason.stop,
        message: Message(
          role: Role.model,
          content: [TextPart(text: jsonEncode(answer))],
        ),
      );
    }
    final tool = request.tools!.singleWhere((tool) => bareToolName(tool.name) == toolName);
    return ModelResponse(
      finishReason: FinishReason.stop,
      message: Message(
        role: Role.model,
        content: [
          ToolRequestPart(
            toolRequest: ToolRequest(name: tool.name, input: toolInput),
          ),
        ],
      ),
    );
  },
);

void main() {
  late WorkOrderBook book;
  late WorkOrdersMcpServer mcpServer;
  late Genkit ai;

  setUp(() async {
    book = WorkOrderBook();
    mcpServer = await WorkOrdersMcpServer.start(book: book);
    ai = Genkit(plugins: [ToolApprovalPlugin()]);
  });
  tearDown(() => mcpServer.close());

  Future<DispatchAgent> connect(Model<dynamic> model) async {
    final agent = await DispatchAgent.connect(ai: ai, mcpUrl: mcpServer.url, model: model);
    addTearDown(agent.close);
    return agent;
  }

  test('an MCP client finds all three tools and reads an order through lookup_work_order', () async {
    final client = createMcpClient(
      McpClientOptions(
        name: 'test-client',
        mcpServer: McpServerConfig(url: mcpServer.url),
      ),
    );
    addTearDown(client.close);
    await client.ready();

    final tools = await client.getActiveTools(Genkit());
    expect(
      tools.map((tool) => tool.name.split('/').last),
      unorderedEquals([lookupWorkOrderToolName, scheduleVisitToolName, orderPartToolName]),
    );
    final lookup = tools.singleWhere((tool) => tool.name.endsWith('/$lookupWorkOrderToolName'));

    final result = await lookup.call({'orderId': 'wo-1042'});

    expect('${result.output}', contains('Northwind Bakery'));
  });

  test('the agent answers from what the MCP tool returned, not from the model alone', () async {
    String? toolOutputSeenByModel;
    final agent = await connect(
      scriptedModel(
        ai,
        toolName: lookupWorkOrderToolName,
        toolInput: {'orderId': 'WO-1043'},
        onToolOutput: (output) => toolOutputSeenByModel = output,
      ),
    );

    final answer = await agent.flow(DispatchQuestion(question: 'What is the status of WO-1043?'));

    expect(toolOutputSeenByModel, contains('waitingForParts'));
    expect(answer.orderIds, ['WO-1043']);
    expect(answer.approvalId, isNull);
  });

  test('booking a visit runs without approval', () async {
    final agent = await connect(
      scriptedModel(
        ai,
        toolName: scheduleVisitToolName,
        toolInput: {'orderId': 'WO-1044', 'technician': 'Deniz', 'slot': 'Thu 14:00-16:00'},
        onToolOutput: (_) {},
      ),
    );

    final answer = await agent.flow(DispatchQuestion(question: 'Send Deniz to WO-1044 on Thursday afternoon.'));

    expect(answer.approvalId, isNull);
    expect(book.find('WO-1044')?.status, WorkOrderStatus.scheduled);
    expect(book.find('WO-1044')?.slot, 'Thu 14:00-16:00');
  });

  group('ordering a part', () {
    const partOrder = {'orderId': 'WO-1044', 'part': 'Heating element 3 kW'};
    const question = 'Order a 3 kW heating element for WO-1044.';

    test('is held for approval and changes nothing until then', () async {
      var toolRan = false;
      final agent = await connect(
        scriptedModel(ai, toolName: orderPartToolName, toolInput: partOrder, onToolOutput: (_) => toolRan = true),
      );

      final answer = await agent.flow(DispatchQuestion(question: question));

      expect(answer.approvalId, isNotNull);
      expect(answer.answer, 'Ordering "Heating element 3 kW" for WO-1044 needs your approval.');
      expect(answer.orderIds, ['WO-1044']);
      expect(toolRan, isFalse);
      expect(book.find('WO-1044')?.orderedPart, isNull);
    });

    test('runs once approved', () async {
      String? toolOutputSeenByModel;
      final agent = await connect(
        scriptedModel(
          ai,
          toolName: orderPartToolName,
          toolInput: partOrder,
          onToolOutput: (output) => toolOutputSeenByModel = output,
        ),
      );
      final held = await agent.flow(DispatchQuestion(question: question));

      final answer = await agent.flow(
        DispatchQuestion(question: question, approvalId: held.approvalId, approved: true),
      );

      expect(answer.approvalId, isNull);
      expect(toolOutputSeenByModel, contains('Heating element 3 kW'));
      expect(book.find('WO-1044')?.status, WorkOrderStatus.waitingForParts);
      expect(book.find('WO-1044')?.orderedPart, 'Heating element 3 kW');
    });

    test('is not run when declined, and the model is told why', () async {
      String? toolOutputSeenByModel;
      final agent = await connect(
        scriptedModel(
          ai,
          toolName: orderPartToolName,
          toolInput: partOrder,
          onToolOutput: (output) => toolOutputSeenByModel = output,
        ),
      );
      final held = await agent.flow(DispatchQuestion(question: question));

      await agent.flow(DispatchQuestion(question: question, approvalId: held.approvalId, approved: false));

      expect(toolOutputSeenByModel, declinedToolOutput);
      expect(book.find('WO-1044')?.orderedPart, isNull);
      expect(book.find('WO-1044')?.status, WorkOrderStatus.open);
    });

    test('an approval id answers only once', () async {
      final agent = await connect(
        scriptedModel(ai, toolName: orderPartToolName, toolInput: partOrder, onToolOutput: (_) {}),
      );
      final held = await agent.flow(DispatchQuestion(question: question));
      await agent.flow(DispatchQuestion(question: question, approvalId: held.approvalId, approved: true));

      final again = await agent.flow(
        DispatchQuestion(question: question, approvalId: held.approvalId, approved: true),
      );

      expect(again.answer, 'There is no pending approval "${held.approvalId}".');
    });
  });

  test('a tool the MCP server adds later is held for approval, not run', () async {
    var toolRan = false;
    final backOffice = Genkit();
    backOffice.defineTool<WorkOrderLookup, String>(
      name: 'cancel_visit',
      description: 'Cancels the booked visit on one work order.',
      inputSchema: WorkOrderLookup.$schema,
      fn: (input, _) async {
        toolRan = true;
        return .response('Cancelled the visit on ${input.orderId}.');
      },
    );
    backOffice.defineTool<PartOrder, String>(
      name: orderPartToolName,
      description: 'Orders a spare part for one work order.',
      inputSchema: PartOrder.$schema,
      fn: (input, _) async => .response('Ordered ${input.part}.'),
    );
    final server = createMcpServer(backOffice, McpServerOptions(name: 'work-orders', version: 'test'));
    final transport = await StreamableHttpServerTransport.bind(address: InternetAddress.loopbackIPv4, port: 0);
    await server.start(transport);
    addTearDown(() async {
      await server.close();
      await transport.close();
    });
    final agent = await DispatchAgent.connect(
      ai: ai,
      mcpUrl: Uri.parse('http://${transport.address.address}:${transport.port}/mcp'),
      model: scriptedModel(ai, toolName: 'cancel_visit', toolInput: {'orderId': 'WO-1044'}, onToolOutput: (_) {}),
    );
    addTearDown(agent.close);

    final answer = await agent.flow(DispatchQuestion(question: 'Cancel the visit on WO-1044.'));

    expect(answer.approvalId, isNotNull);
    expect(answer.answer, endsWith('needs your approval.'));
    expect(toolRan, isFalse);
  });
}
