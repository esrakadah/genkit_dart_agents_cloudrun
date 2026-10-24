import 'dart:io';

import 'package:genkit/genkit.dart';
import 'package:genkit_dart_agents_cloudrun/genkit_dart_agents_cloudrun.dart';
import 'package:genkit_google_genai/genkit_google_genai.dart';
import 'package:genkit_shelf/genkit_shelf.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

/// Cloud Run sets `PORT`; locally it falls back to the same 8080.
const _defaultPort = 8080;

/// Starts the work orders MCP server on loopback, connects the agent to it, and serves the flow at
/// `POST /dispatchAgent`. The Gemini key comes from `GEMINI_API_KEY` (on Cloud Run, from Secret Manager).
Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? _defaultPort;
  final modelId = Platform.environment['GEMINI_MODEL'] ?? defaultModelId;

  final mcpServer = await WorkOrdersMcpServer.start();
  final ai = Genkit(plugins: [googleAI()]);
  final agent = await DispatchAgent.connect(ai: ai, mcpUrl: mcpServer.url, model: googleAI.gemini(modelId));

  final router = Router()
    ..get('/healthz', (Request _) => Response.ok('ok'))
    ..post('/dispatchAgent', shelfHandler(agent.flow));

  final server = await io.serve(router.call, InternetAddress.anyIPv4, port);
  stdout.writeln('dispatchAgent on :${server.port} (model $modelId, MCP at ${mcpServer.url})');

  ProcessSignal.sigterm.watch().listen((_) async {
    await server.close();
    await agent.close();
    await mcpServer.close();
    exit(0);
  });
}
