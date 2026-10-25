# Upstream issue draft: interrupt restart cannot find a namespaced tool

Not filed yet. Target repository: [genkit-ai/genkit-dart](https://github.com/genkit-ai/genkit-dart/issues).
Checked on 25 Oct 2026: no existing issue or PR covers this, and `main` still has the same code.

---

**Title:** `interruptRestart` fails with "Tool <name> not found" for a tool whose name has a namespace (`ns/tool`)

## Versions

- genkit 1.0.1 (latest on pub.dev), also unchanged on `main` as of 25 Oct 2026
- genkit_middleware 1.0.1
- Dart 3.12.2, macOS arm64

## Summary

A tool registered under a namespaced name such as `work-orders/order_part` (for example an MCP tool from
`genkit_mcp`) is presented to the model under its short name `order_part`. The normal tool loop resolves the
model's request through the short-name map, so the tool runs. When the same call is interrupted (here by the
`toolApproval` middleware) and resumed with `interruptRestart`, generation fails with
`Tool order_part not found`. The same flow with a tool named plainly `order_part` works.

## Minimal reproduction

`pubspec.yaml` depends on `genkit: ^1.0.1`, `genkit_middleware: ^1.0.1` and `test`.

```dart
import 'package:genkit/genkit.dart';
import 'package:genkit_middleware/genkit_middleware.dart';
import 'package:test/test.dart';

/// Asks for the one tool it was given, then answers with the tool's output.
Model defineFakeModel(Genkit ai) => ai.defineModel(
  name: 'fake',
  fn: (request, _) async {
    final last = request.messages.last;
    if (last.role == Role.tool) {
      return ModelResponse(
        finishReason: FinishReason.stop,
        message: Message(
          role: Role.model,
          content: [TextPart(text: 'done: ${last.content.first.toolResponse?.output}')],
        ),
      );
    }
    return ModelResponse(
      finishReason: FinishReason.stop,
      message: Message(
        role: Role.model,
        content: [
          ToolRequestPart(
            toolRequest: ToolRequest(name: request.tools!.single.name, input: {'part': 'pump'}),
          ),
        ],
      ),
    );
  },
);

Future<GenerateResult<dynamic>> approveAndRestart(String toolName) async {
  final ai = Genkit(plugins: [ToolApprovalPlugin()], promptDir: null, isDevEnv: false);
  final model = defineFakeModel(ai);
  final tool = ai.defineTool<dynamic, String>(
    name: toolName,
    description: 'Orders a spare part.',
    fn: (input, _) async => .response('ordered'),
  );

  final first = await ai.generate(
    model: model,
    prompt: 'order a pump',
    tools: [tool],
    use: [toolApproval(approved: [])],
  );
  expect(first.finishReason, FinishReason.interrupted);
  final interrupt = first.interrupts.single;

  return ai.generate(
    model: model,
    messages: first.messages,
    tools: [tool],
    use: [toolApproval(approved: [])],
    interruptRestart: [
      interrupt.restart({'tool-approved': true}),
    ],
  );
}

void main() {
  test('restart of a plain tool runs it', () async {
    expect((await approveAndRestart('order_part')).text, 'done: ordered');
  });

  test('restart of a namespaced tool runs it', () async {
    expect((await approveAndRestart('work-orders/order_part')).text, 'done: ordered');
  });
}
```

## Expected

Both tests pass: the restarted call runs the tool and the model answers `done: ordered`.

## Actual

The plain tool passes. The namespaced tool is interrupted under its short name, and the restart resolves to a
failed response instead of running the tool. The restarted call returns `finishReason: FinishReason.failed`
with `finishMessage: 'Tool order_part not found'`, and the tool function is never called:

```text
00:00 +1: test/restart_test.dart: restart of a namespaced tool runs it
00:00 +1 -1: test/restart_test.dart: restart of a namespaced tool runs it [E]
  Expected: 'done: ordered'
    Actual: ''
```

## Root cause

All references are to `packages/genkit/lib/src/ai/generate.dart` in genkit 1.0.1 (identical on `main`).

- `_resolveTools` (around line 188) builds `toolMap` keyed by `shortToolName(tool.name)`, so `order_part` maps to
  the tool registered as `work-orders/order_part`.
- The tool loop in `_runGenerateLoop` passes it on: `_executeTools(..., toolMap: toolMap)` (lines 693 to 700).
- The resume path in `coreGenerate` (lines 872 to 878) calls `_executeTools(generateRegistry, resumeRestart, ...)`
  without `toolMap:`. `_executeTools` (lines 1434 to 1439) then falls back to
  `registry.lookupAction(.tool, 'order_part')`, which misses because the tool is registered under its full name,
  and throws `GenkitException('Tool order_part not found')`.

The restart request carries the short name because that is the name the model saw and echoed back.

## Suggested fix

Resolve the tools on the restart path the same way the loop does, and pass the map through. `toolMap` is not in
scope in `coreGenerate`, so this is a few lines rather than one:

```dart
_assertResumable(opts.messages);
final restartTools = await _resolveTools(generateRegistry, opts.tools, resolvedMiddleware);
execution = await _executeTools(
  restartTools.registry,
  resumeRestart.cast<ToolRequestPart>().toList(),
  c.context,
  cancel: c.cancel,
  middleware: resolvedMiddleware,
  toolMap: restartTools.toolMap,
);
```

With this change applied to a local copy of genkit 1.0.1 (via `dependency_overrides`), both tests above pass.

## Workaround

Define a local tool under the bare name that forwards to the namespaced one, and pass that instead:

```dart
final orderPart = ai.defineTool<PartOrder, String>(
  name: 'order_part',
  description: mcpOrderPart.description ?? 'Orders a spare part.',
  inputSchema: PartOrder.$schema,
  fn: (input, _) async => .response('${(await mcpOrderPart.call(input.toJson())).output}'),
);
```

The restart path then finds `order_part` by a direct registry lookup.
