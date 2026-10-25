import 'package:genkit/client.dart';
import 'package:genkit_dart_agents_cloudrun/schemas.dart';
import 'package:http/http.dart' as http;

/// Calls the `dispatchAgent` flow on the agent server (locally or on Cloud Run) with the Genkit client protocol.
class DispatchClient {
  DispatchClient({required Uri baseUrl, http.Client? httpClient})
    : _action = defineRemoteAction(
        url: baseUrl.resolve('dispatchAgent').toString(),
        httpClient: httpClient,
        inputSchema: DispatchQuestion.$schema,
        outputSchema: DispatchAnswer.$schema,
      );

  final RemoteAction<DispatchQuestion, DispatchAnswer, void, void> _action;

  Future<DispatchAnswer> ask(String question) => _action(input: DispatchQuestion(question: question));

  /// Answers a held tool call: [approved] true runs it, false declines it. Each [approvalId] answers once.
  Future<DispatchAnswer> decide({required String question, required String approvalId, required bool approved}) =>
      _action(
        input: DispatchQuestion(question: question, approvalId: approvalId, approved: approved),
      );
}
