import 'dart:convert';

import 'package:genkit/genkit.dart';
import 'package:genkit_dart_agents_cloudrun/genkit_dart_agents_cloudrun.dart';
import 'package:genkit_mcp/genkit_mcp.dart';
import 'package:test/test.dart';

void main() {
  late WorkOrdersMcpServer mcpServer;

  setUp(() async => mcpServer = await WorkOrdersMcpServer.start());
  tearDown(() => mcpServer.close());

  test('an MCP client finds lookup_work_order and reads an order through it', () async {
    final client = createMcpClient(
      McpClientOptions(
        name: 'test-client',
        mcpServer: McpServerConfig(url: mcpServer.url),
      ),
    );
    addTearDown(client.close);
    await client.ready();

    final tools = await client.getActiveTools(Genkit());
    final lookup = tools.singleWhere((tool) => tool.name.endsWith('/$lookupWorkOrderToolName'));

    final result = await lookup.call({'orderId': 'wo-1042'});

    expect('${result.output}', contains('Northwind Bakery'));
  });

  test('the agent answers from what the MCP tool returned, not from the model alone', () async {
    final ai = Genkit();
    String? toolOutputSeenByModel;
    final model = ai.defineModel(
      name: 'fake-dispatcher',
      fn: (request, _) async {
        final last = request.messages.last;
        if (last.role == Role.tool) {
          toolOutputSeenByModel = '${last.content.first.toolResponse?.output}';
          final answer = {
            'answer': 'WO-1043 is waiting for parts.',
            'orderIds': ['WO-1043'],
          };
          return ModelResponse(
            finishReason: FinishReason.stop,
            message: Message(
              role: Role.model,
              content: [TextPart(text: jsonEncode(answer))],
            ),
          );
        }
        final toolName = request.tools!.single.name;
        return ModelResponse(
          finishReason: FinishReason.stop,
          message: Message(
            role: Role.model,
            content: [
              ToolRequestPart(
                toolRequest: ToolRequest(name: toolName, input: {'orderId': 'WO-1043'}),
              ),
            ],
          ),
        );
      },
    );

    final agent = await DispatchAgent.connect(ai: ai, mcpUrl: mcpServer.url, model: model);
    addTearDown(agent.close);

    final answer = await agent.flow(DispatchQuestion(question: 'What is the status of WO-1043?'));

    expect(toolOutputSeenByModel, contains('waitingForParts'));
    expect(answer.orderIds, ['WO-1043']);
    expect(answer.answer, contains('waiting for parts'));
  });
}
