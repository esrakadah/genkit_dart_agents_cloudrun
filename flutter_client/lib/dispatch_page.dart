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
  const _Answered(this.question, this.answer);
  final String question;
  final DispatchAnswer answer;
}

/// A held answer whose approval or decline is on its way to the flow; the answer stays on screen meanwhile.
final class _Deciding extends _Answered {
  const _Deciding(super.question, super.answer);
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

/// Material's minimum accessible tap target, in logical pixels.
const _minimumTapTarget = 48.0;

class _DispatchPageState extends State<DispatchPage> {
  final _question = TextEditingController(text: 'What is the status of WO-1043?');
  _AskState _state = const _Idle();

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  bool get _isBusy => _state is _Asking || _state is _Deciding;

  Future<void> _ask() async {
    final question = _question.text.trim();
    if (question.isEmpty || _isBusy) return;
    setState(() => _state = const _Asking());
    try {
      final answer = await widget.client.ask(question);
      if (mounted) setState(() => _state = _Answered(question, answer));
    } on Object catch (error) {
      if (mounted) setState(() => _state = _Failed('$error'));
    }
  }

  Future<void> _decide({required bool approved}) async {
    final held = _state;
    if (held is! _Answered || held is _Deciding) return;
    final approvalId = held.answer.approvalId;
    if (approvalId == null) return;
    setState(() => _state = _Deciding(held.question, held.answer));
    try {
      final answer = await widget.client.decide(question: held.question, approvalId: approvalId, approved: approved);
      if (mounted) setState(() => _state = _Answered(held.question, answer));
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
            onPressed: _isBusy ? null : _ask,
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
                    if (answer.approvalId != null) ...[
                      const SizedBox(height: 16),
                      _ApprovalRow(
                        onDecide: _state is _Deciding ? null : (approved) => _decide(approved: approved),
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

/// Approve and Decline for a part order the agent holds until a person says yes or no.
class _ApprovalRow extends StatelessWidget {
  const _ApprovalRow({required this.onDecide});

  /// Null while a decision is in flight, which disables both buttons.
  final ValueChanged<bool>? onDecide;

  @override
  Widget build(BuildContext context) {
    final onDecide = this.onDecide;
    const minimumSize = Size(_minimumTapTarget, _minimumTapTarget);
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: onDecide == null ? null : () => onDecide(true),
          style: FilledButton.styleFrom(minimumSize: minimumSize),
          icon: const Icon(Icons.check),
          label: const Text('Approve', semanticsLabel: 'Approve part order'),
        ),
        OutlinedButton.icon(
          onPressed: onDecide == null ? null : () => onDecide(false),
          style: OutlinedButton.styleFrom(minimumSize: minimumSize),
          icon: const Icon(Icons.close),
          label: const Text('Decline', semanticsLabel: 'Decline part order'),
        ),
      ],
    );
  }
}
