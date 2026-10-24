# Full-Stack Dart Agents: Genkit Dart & Flutter on Cloud Run

A field service dispatch agent written in Dart, for the DevFest 2026 talk of the same name (Hatay 28 Nov, Adana 11 Dec if
the organisers pick it). Everything a dispatcher asks goes through one Genkit flow. The agent knows the back office only
through an MCP tool. All work order data is made up.

```text
POST /dispatchAgent ──> Genkit flow `dispatchAgent` ──> Gemini (tool calling, structured output)
                                  │
                                  └──> MCP client ──HTTP──> work-orders MCP server ──> lookup_work_order
```

- `lib/src/work_orders.dart`: the demo back office.
- `lib/src/work_orders_mcp_server.dart`: the back office as an MCP server (Streamable HTTP, loopback). Any MCP client
  can call `lookup_work_order`, not only this agent.
- `lib/src/dispatch_agent.dart`: the flow. Its system prompt forbids answering about an order it has not looked up.
- `bin/server.dart`: starts both and serves the flow with `genkit_shelf` on `PORT` (8080 by default), plus `GET /healthz`.

## Run

```bash
dart pub get
dart run build_runner build
GEMINI_API_KEY=... dart run bin/server.dart
curl -X POST http://localhost:8080/dispatchAgent -H 'Content-Type: application/json' \
  -d '{"data": {"question": "What is the status of WO-1043?"}}'
```

With the Genkit Developer UI: `genkit start -- dart run bin/server.dart`. `GEMINI_MODEL` overrides the model
(`defaultModelId` in `dispatch_agent.dart`).

## Check

```bash
dart analyze
dart test
```

The agent test drives the full loop with a fake model: the model asks for the MCP tool, the tool answers over HTTP, the
flow returns the structured answer. No Gemini call and no key needed.

## Container

`Dockerfile` compiles `bin/server.dart` to one native binary on a `scratch` image (about 21 MB):

```bash
docker build -t genkit-dispatch-agent .
docker run --rm -p 8080:8080 -e GEMINI_API_KEY=... genkit-dispatch-agent
```

## Not built yet

- The Cloud Run deploy: the project, the key in Secret Manager, `gcloud run deploy --source .`. It waits for a project
  choice.
- The Flutter client calling `dispatchAgent` through `package:genkit/client.dart`.
- More tools (schedule a visit, order a part), and a tool that needs approval (`genkit_middleware` `toolApproval`).
