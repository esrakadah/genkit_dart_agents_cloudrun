import 'package:genkit/genkit.dart';
import 'package:genkit_dart_agents_cloudrun/src/schemas.dart';
import 'package:genkit_mcp/genkit_mcp.dart';
import 'package:logging/logging.dart';

/// The Gemini model the agent runs on, in one place.
const defaultModelId = 'gemini-3.5-flash-lite';

/// A model call plus each tool round trip; enough for "look up two orders, then answer".
const maxAgentTurns = 5;

const _systemPrompt =
    'You are the dispatch assistant of a small field service company. Answer questions about work orders. '
    'Always look a work order up with the lookup tool before you say anything about it, and never invent a '
    'site, technician or slot. If the tool finds nothing, say so. Answer in the language of the question, in '
    'two or three sentences, and list every work order id you looked up in orderIds.';

final _log = Logger('dispatch_agent');

/// The agent: a Genkit flow whose only knowledge of the back office comes through MCP tools.
class DispatchAgent {
  DispatchAgent._(this.flow, this._mcpClient);

  /// `dispatchAgent`: a [DispatchQuestion] in, a [DispatchAnswer] out. Served over HTTP by `bin/server.dart`.
  final Flow<DispatchQuestion, DispatchAnswer, void, void> flow;

  final GenkitMcpClient _mcpClient;

  /// Connects to the work orders MCP server at [mcpUrl] and defines the flow on [ai] with [model].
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
    final tools = await mcpClient.getActiveTools(ai);

    final flow = ai.defineFlow<DispatchQuestion, DispatchAnswer, void, void>(
      name: 'dispatchAgent',
      inputSchema: DispatchQuestion.$schema,
      outputSchema: DispatchAnswer.$schema,
      fn: (input, _) async {
        try {
          final response = await ai.generate(
            model: model,
            system: _systemPrompt,
            prompt: input.question,
            tools: tools,
            maxTurns: maxAgentTurns,
            outputSchema: DispatchAnswer.$schema,
          );
          final answer = response.output;
          if (answer == null) {
            // A rejected API key also lands here, as an empty response, so the finish reason is the useful part.
            throw StateError(
              'The model returned no structured answer (finish ${response.finishReason}: '
              '${response.finishMessage ?? 'no message'}): ${response.text}',
            );
          }
          return answer;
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
