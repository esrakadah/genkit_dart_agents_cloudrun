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
- `bin/server.dart`: starts both and serves the flow with `genkit_shelf` on `PORT` (8080 by default), plus `GET /health`.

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

## Flutter client

`flutter_client/` (web, iOS, macOS) asks the flow through `package:genkit/client.dart` and shows the answer with the
work orders the agent looked up. It shares the flow's types through `package:genkit_dart_agents_cloudrun/schemas.dart`,
which has no `dart:io`, so the web build works.

```bash
cd flutter_client
flutter run -d chrome --dart-define=AGENT_URL=http://127.0.0.1:8080/
```

The server allows any origin by default; `ALLOWED_ORIGINS=https://a.dev,https://b.dev` narrows it. Flow errors are logged
to stderr with their cause (Cloud Run shows them in the service logs); the client only gets a generic 500.

## Cloud Run

Deployed as `genkit-dispatch-agent` in `devfest-backyard-barista-2026` (`europe-west3`), private: only callers with
`roles/run.invoker` get through, everyone else gets a 403. The key is the project's `gemini-api-key` secret, the same
AI Studio key and prepaid credits as Backyard Barista.

```bash
gcloud run deploy genkit-dispatch-agent --source . --project devfest-backyard-barista-2026 --region europe-west3 \
  --no-allow-unauthenticated --max-instances 1 --set-secrets GEMINI_API_KEY=gemini-api-key:latest
curl -X POST https://genkit-dispatch-agent-389486729482.europe-west3.run.app/dispatchAgent \
  -H "Authorization: Bearer $(gcloud auth print-identity-token)" -H 'Content-Type: application/json' \
  -d '{"data": {"question": "What is the status of WO-1043?"}}'
```

The Flutter client can't call the private service yet: it sends no identity token. `gcloud run services proxy
genkit-dispatch-agent --region europe-west3 --project devfest-backyard-barista-2026` serves it on localhost with your
credentials, so `AGENT_URL=http://127.0.0.1:8080/` works through the proxy.

## Not built yet

- More tools (schedule a visit, order a part), and a tool that needs approval (`genkit_middleware` `toolApproval`).
