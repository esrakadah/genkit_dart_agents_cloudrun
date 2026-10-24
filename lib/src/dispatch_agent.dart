import 'package:genkit/genkit.dart';
import 'package:genkit_dart_agents_cloudrun/src/schemas.dart';
import 'package:genkit_mcp/genkit_mcp.dart';

/// The Gemini model the agent runs on, in one place.
const defaultModelId = 'gemini-3.5-flash-lite';

/// A model call plus each tool round trip; enough for "look up two orders, then answer".
const maxAgentTurns = 5;

const _systemPrompt =
    'You are the dispatch assistant of a small field service company. Answer questions about work orders. '
    'Always look a work order up with the lookup tool before you say anything about it, and never invent a '
    'site, technician or slot. If the tool finds nothing, say so. Answer in the language of the question, in '
    'two or three sentences, and list every work order id you looked up in orderIds.';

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
        final response = await ai.generate(
          model: model,
          system: _systemPrompt,
          prompt: input.question,
          tools: tools,
          maxTurns: maxAgentTurns,
          outputSchema: DispatchAnswer.$schema,
        );
        final answer = response.output;
        if (answer == null) throw StateError('The model returned no structured answer: ${response.text}');
        return answer;
      },
    );
    return DispatchAgent._(flow, mcpClient);
  }

  Future<void> close() => _mcpClient.close();
}
