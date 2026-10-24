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
}
