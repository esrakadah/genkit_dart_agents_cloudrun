import 'package:genkit/genkit.dart';
import 'package:genkit_dart_agents_cloudrun/src/schemas.dart';
import 'package:genkit_dart_agents_cloudrun/src/work_orders_mcp_server.dart';
import 'package:genkit_mcp/genkit_mcp.dart';
import 'package:genkit_middleware/genkit_middleware.dart';
import 'package:logging/logging.dart';

/// The Gemini model the agent runs on, in one place.
const defaultModelId = 'gemini-3.5-flash-lite';

/// A model call plus each tool round trip; enough for "look up two orders, then answer".
const maxAgentTurns = 5;

/// The tools that run without a person's OK. Any other tool, including one the MCP server adds later, is held
/// for approval.
const Set<String> toolsWithoutApproval = {lookupWorkOrderToolName, scheduleVisitToolName};

/// What the held tool call gets back when the dispatcher says no, so the model can tell the user.
const declinedToolOutput = 'Declined by the dispatcher. Nothing was ordered.';

const _systemPrompt =
    'You are the dispatch assistant of a small field service company. Answer questions about work orders, '
    'book visits and order spare parts with your tools. Always look a work order up with the lookup tool before '
    'you say anything about it or change it, and never invent a site, technician, slot or part. If a tool finds '
    'nothing or is declined, say so. Answer in the language of the question, in two or three sentences, and list '
    'every work order id you looked up or changed in orderIds.';

final _log = Logger('dispatch_agent');

/// A generation stopped before a tool call that needs a person's OK.
class _PendingApproval {
  const _PendingApproval(this.messages, this.interrupt);

  final List<Message> messages;
  final ToolRequestPart interrupt;
}

/// The agent: a Genkit flow whose only knowledge of the back office comes through MCP tools.
///
/// Looking up and booking run straight away. Ordering a part costs money, so `toolApproval` stops the flow
/// before it, and before any tool not in [toolsWithoutApproval]; the answer carries an `approvalId`, and the next
/// call sends it back with `approved`.
class DispatchAgent {
  DispatchAgent._(this.flow, this._mcpClient);

  /// `dispatchAgent`: a [DispatchQuestion] in, a [DispatchAnswer] out. Served over HTTP by `bin/server.dart`.
  final Flow<DispatchQuestion, DispatchAnswer, void, void> flow;

  final GenkitMcpClient _mcpClient;

  /// Connects to the work orders MCP server at [mcpUrl] and defines the flow on [ai] with [model].
  ///
  /// [ai] must have [ToolApprovalPlugin] registered, or the `toolApproval` middleware cannot be resolved.
  static Future<DispatchAgent> connect({
    required Genkit ai,
    required Uri mcpUrl,
    required ModelRef<dynamic> model,
  }) async {
    final mcpClient = createMcpClient(
      McpClientOptions(
        name: 'dispatch-agent',
        mcpServer: McpServerConfig(url: mcpUrl),
      ),
    );
    await mcpClient.ready();
    final mcpTools = await mcpClient.getActiveTools(ai);
    final mcpOrderPart = mcpTools.singleWhere((tool) => bareToolName(tool.name) == orderPartToolName);
    // Genkit 1.0.1 restarts an approved call by the bare name it sent the model and skips the short-name map
    // the normal tool loop uses, so `work-orders/order_part` is never found. A local `order_part` that forwards
    // to the MCP tool is.
    final orderPart = ai.defineTool<PartOrder, String>(
      name: orderPartToolName,
      description: mcpOrderPart.description ?? 'Orders a spare part for one work order.',
      inputSchema: PartOrder.$schema,
      fn: (input, _) async => .response('${(await mcpOrderPart.call(input.toJson())).output}'),
    );
    final tools = [...mcpTools.where((tool) => tool != mcpOrderPart), orderPart];
    // The MCP client lists `work-orders/<name>`, but the model calls the bare `<name>`; allow both spellings.
    final runWithoutApproval = [
      for (final tool in tools)
        if (toolsWithoutApproval.contains(bareToolName(tool.name))) ...[tool.name, bareToolName(tool.name)],
    ];
    // In memory: with Cloud Run's single instance a pending approval survives until the instance restarts.
    final pending = <String, _PendingApproval>{};
    var approvalCount = 0;

    Future<DispatchAnswer> run({
      List<Message>? messages,
      String? prompt,
      List<ToolRequestPart>? restart,
      List<InterruptResponse>? respond,
    }) async {
      final response = await ai.generate(
        model: model,
        system: messages == null ? _systemPrompt : null,
        prompt: prompt,
        messages: messages,
        tools: tools,
        maxTurns: maxAgentTurns,
        outputSchema: DispatchAnswer.$schema,
        use: [toolApproval(approved: runWithoutApproval)],
        interruptRestart: restart,
        interruptRespond: respond,
      );
      if (response.finishReason == FinishReason.interrupted) {
        final interrupt = response.interrupts.first;
        final approvalId = 'approval-${++approvalCount}';
        pending[approvalId] = _PendingApproval(response.messages, interrupt);
        return describePendingApproval(interrupt.toolRequest, approvalId);
      }
      final answer = response.output;
      if (answer == null) {
        // A rejected API key also lands here, as an empty response, so the finish reason is the useful part.
        throw StateError(
          'The model returned no structured answer (finish ${response.finishReason}: '
          '${response.finishMessage ?? 'no message'}): ${response.text}',
        );
      }
      return answer;
    }

    final flow = ai.defineFlow<DispatchQuestion, DispatchAnswer, void, void>(
      name: 'dispatchAgent',
      inputSchema: DispatchQuestion.$schema,
      outputSchema: DispatchAnswer.$schema,
      fn: (input, _) async {
        try {
          final approvalId = input.approvalId;
          if (approvalId == null) return await run(prompt: input.question);
          final held = pending.remove(approvalId);
          if (held == null) {
            return DispatchAnswer(answer: 'There is no pending approval "$approvalId".', orderIds: []);
          }
          return input.approved ?? false
              ? await run(
                  messages: held.messages,
                  restart: [
                    held.interrupt.restart({'tool-approved': true}),
                  ],
                )
              : await run(messages: held.messages, respond: [InterruptResponse(held.interrupt, declinedToolOutput)]);
        } on Object catch (error, stackTrace) {
          // The HTTP client only sees a generic 500, so the cause is logged here, where Cloud Run collects it.
          _log.severe('dispatchAgent failed for "${input.question}"', error, stackTrace);
          rethrow;
        }
      },
    );
    return DispatchAgent._(flow, mcpClient);
  }

  Future<void> close() => _mcpClient.close();
}

/// The answer for a tool call held for approval: what it would do, and the id to approve it with.
DispatchAnswer describePendingApproval(ToolRequest request, String approvalId) {
  final input = switch (request.input) {
    final Map<String, dynamic> map => map,
    _ => const <String, dynamic>{},
  };
  final orderId = '${input['orderId'] ?? ''}';
  final action = bareToolName(request.name) == orderPartToolName
      ? 'Ordering "${input['part']}" for $orderId'
      : 'Running ${request.name} for $orderId';
  return DispatchAnswer(
    answer: '$action needs your approval.',
    orderIds: [if (orderId.isNotEmpty) orderId],
    approvalId: approvalId,
  );
}

/// [name] without the MCP server prefix: `work-orders/order_part` becomes `order_part`.
String bareToolName(String name) => name.split('/').last;
