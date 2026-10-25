import 'dart:io';

import 'package:genkit/genkit.dart';
import 'package:genkit/io.dart';
import 'package:genkit_dart_agents_cloudrun/genkit_dart_agents_cloudrun.dart';
import 'package:genkit_google_genai/genkit_google_genai.dart';
import 'package:genkit_middleware/genkit_middleware.dart';
import 'package:genkit_shelf/genkit_shelf.dart';
import 'package:logging/logging.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

/// Cloud Run sets `PORT`; locally it falls back to the same 8080.
const _defaultPort = 8080;

/// Origins the Flutter web client may call from, comma separated in `ALLOWED_ORIGINS`. CORS is no access control:
/// any non-browser client can still call the flow.
List<String> _allowedOrigins() =>
    (Platform.environment['ALLOWED_ORIGINS'] ?? '*').split(',').map((origin) => origin.trim()).toList();

/// Starts the work orders MCP server on loopback, connects the agent to it, and serves the flow at
/// `POST /dispatchAgent`, with CORS for the Flutter web client. The Gemini key comes from `GEMINI_API_KEY` (on Cloud
/// Run, from Secret Manager).
Future<void> main() async {
  Logger.root.level = Level.INFO;
  Logger.root.onRecord.listen((record) {
    stderr.writeln('${record.level.name} ${record.loggerName}: ${record.message}');
    if (record.error != null) stderr.writeln('  ${record.error}');
  });
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? _defaultPort;
  final modelId = Platform.environment['GEMINI_MODEL'] ?? defaultModelId;

  final mcpServer = await WorkOrdersMcpServer.start();
  final ai = Genkit(plugins: [googleAI(), ToolApprovalPlugin()]);
  final agent = await DispatchAgent.connect(ai: ai, mcpUrl: mcpServer.url, model: googleAI.gemini(modelId));

  final flows = GenkitRouter()..addAction(agent.flow);
  // Not /healthz: Cloud Run's front end reserves paths ending in "z" and never forwards them to the container.
  final health = Router()..get('/health', (Request _) => Response.ok('ok'));
  final handler = Cascade()
      .add(health.call)
      .add(flows.asShelfHandler(cors: CorsOptions(allowedOrigins: _allowedOrigins())))
      .handler;

  final server = await io.serve(handler, InternetAddress.anyIPv4, port);
  stdout.writeln('dispatchAgent on :${server.port} (model $modelId, MCP at ${mcpServer.url})');

  ProcessSignal.sigterm.watch().listen((_) async {
    await server.close();
    await agent.close();
    await mcpServer.close();
    exit(0);
  });
}
