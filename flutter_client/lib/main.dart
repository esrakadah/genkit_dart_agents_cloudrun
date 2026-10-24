import 'package:dispatch_client/dispatch_client.dart';
import 'package:dispatch_client/dispatch_page.dart';
import 'package:flutter/material.dart';

/// Where the agent server runs: `--dart-define=AGENT_URL=https://<service>.run.app/` for Cloud Run.
const agentUrl = String.fromEnvironment('AGENT_URL', defaultValue: 'http://localhost:8080/');

void main() {
  runApp(DispatchApp(client: DispatchClient(baseUrl: Uri.parse(agentUrl))));
}

class DispatchApp extends StatelessWidget {
  const DispatchApp({required this.client, super.key});

  final DispatchClient client;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Dispatch agent',
    theme: ThemeData(colorSchemeSeed: const Color(0xFF4285F4)),
    home: DispatchPage(client: client),
  );
}
