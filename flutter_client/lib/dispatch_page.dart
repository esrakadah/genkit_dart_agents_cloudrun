import 'package:dispatch_client/dispatch_client.dart';
import 'package:flutter/material.dart';
import 'package:genkit_dart_agents_cloudrun/schemas.dart';

sealed class _AskState {
  const _AskState();
}

final class _Idle extends _AskState {
  const _Idle();
}

final class _Asking extends _AskState {
  const _Asking();
}

final class _Answered extends _AskState {
  const _Answered(this.answer);
  final DispatchAnswer answer;
}

final class _Failed extends _AskState {
  const _Failed(this.message);
  final String message;
}

/// One question to the dispatch agent, its answer, and the work orders it looked up.
class DispatchPage extends StatefulWidget {
  const DispatchPage({required this.client, super.key});

  final DispatchClient client;

  @override
  State<DispatchPage> createState() => _DispatchPageState();
}

class _DispatchPageState extends State<DispatchPage> {
  final _question = TextEditingController(text: 'What is the status of WO-1043?');
  _AskState _state = const _Idle();

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final question = _question.text.trim();
    if (question.isEmpty || _state is _Asking) return;
    setState(() => _state = const _Asking());
    try {
      final answer = await widget.client.ask(question);
      if (mounted) setState(() => _state = _Answered(answer));
    } on Object catch (error) {
      if (mounted) setState(() => _state = _Failed('$error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Dispatch agent')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _question,
            decoration: const InputDecoration(labelText: 'Ask about a work order', border: OutlineInputBorder()),
            onSubmitted: (_) => _ask(),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _state is _Asking ? null : _ask,
            icon: const Icon(Icons.support_agent),
            label: const Text('Ask'),
          ),
          const SizedBox(height: 24),
          switch (_state) {
            _Idle() => const SizedBox.shrink(),
            _Asking() => const Center(child: CircularProgressIndicator()),
            _Failed(:final message) => Text(message, style: TextStyle(color: theme.colorScheme.error)),
            _Answered(:final answer) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(answer.answer, style: theme.textTheme.bodyLarge),
                    if (answer.orderIds.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [for (final orderId in answer.orderIds) Chip(label: Text(orderId))],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          },
        ],
      ),
    );
  }
}
