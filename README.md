# Full-Stack Dart Agents: Genkit Dart & Flutter on Cloud Run

A field service dispatch agent written in Dart, the code behind
[Human-in-the-Loop Agents in Pure Dart](https://dev.to/gde/human-in-the-loop-agents-in-pure-dart-genkit-mcp-and-an-approval-gate-on-cloud-run-4gmc)
on dev.to. Everything a dispatcher asks goes through one Genkit flow. The agent knows the back office only through MCP
tools. All work order data is made up.

```text
POST /dispatchAgent ──> Genkit flow `dispatchAgent` ──> Gemini (tool calling, structured output)
                                  │
                                  ├──> toolApproval middleware: order_part waits for a person's OK
                                  ├──> local order_part adapter (forwards to MCP to bypass issue #657)
                                  └──> MCP client ──HTTP──> work-orders MCP server ──> lookup_work_order
                                                                                   ├─> schedule_visit
                                                                                   └─> order_part
```

- `lib/src/work_orders.dart`: the demo back office, in memory: a booking or a part order lasts until the process
  restarts.
- `lib/src/work_orders_mcp_server.dart`: the back office as an MCP server (Streamable HTTP, loopback) with three tools:
  `lookup_work_order`, `schedule_visit` and `order_part`. Any MCP client can call them, not only this agent.
- `lib/src/dispatch_agent.dart`: the flow. Its system prompt forbids answering about or changing an order it has not
  looked up. Looking up and booking run straight away; ordering a part costs money, so `toolApproval`
  (`genkit_middleware`) stops the flow before it.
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

## Approving a part order

A question that leads to `order_part` comes back without running it, with an `approvalId`:

```bash
curl -X POST http://localhost:8080/dispatchAgent -H 'Content-Type: application/json' \
  -d '{"data": {"question": "Order a 3 kW heating element for WO-1044."}}'
# {"result": {"answer": "Ordering \"Heating element 3 kW\" for WO-1044 needs your approval.",
#             "orderIds": ["WO-1044"], "approvalId": "approval-1"}}
curl -X POST http://localhost:8080/dispatchAgent -H 'Content-Type: application/json' \
  -d '{"data": {"question": "Order a 3 kW heating element for WO-1044.", "approvalId": "approval-1", "approved": true}}'
```

`"approved": true` restarts the held call and the model answers from its result; `false` hands the model a refusal
instead and nothing is ordered. Each `approvalId` answers once. Held calls live in the server's memory, which is enough
with Cloud Run's single instance (`--max-instances 1`); a restart forgets them.

Genkit Dart 1.0.1 restarts an approved call by the short name the model saw and skips the short-name map the normal
tool loop uses, so a namespaced MCP tool (`work-orders/order_part`) is "not found" on restart. The agent wraps
`order_part` in a local tool of the same short name that forwards to the MCP one.

## Check

```bash
dart analyze
dart test
```

The agent tests drive the full loop with a fake model: the model asks for an MCP tool, the tool answers over HTTP, the
flow returns the structured answer. They also cover a part order held, approved, declined and answered twice. No Gemini
call and no key needed.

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

Deployed as `genkit-dispatch-agent` in `<YOUR_PROJECT_ID>` (`europe-west3`), private: only callers with
`roles/run.invoker` get through, everyone else gets a 403. The key is the project's `gemini-api-key` secret, the same
AI Studio key and prepaid credits as Backyard Barista.

```bash
gcloud run deploy genkit-dispatch-agent --source . --project <YOUR_PROJECT_ID> --region europe-west3 \
  --no-allow-unauthenticated --max-instances 1 --set-secrets GEMINI_API_KEY=gemini-api-key:latest
curl -X POST https://genkit-dispatch-agent-<PROJECT_NUMBER>.europe-west3.run.app/dispatchAgent \
  -H "Authorization: Bearer $(gcloud auth print-identity-token)" -H 'Content-Type: application/json' \
  -d '{"data": {"question": "What is the status of WO-1043?"}}'
```

The Flutter client can't call the private service yet: it sends no identity token. `gcloud run services proxy
genkit-dispatch-agent --region europe-west3 --project <YOUR_PROJECT_ID>` serves it on localhost with your
credentials, so `AGENT_URL=http://127.0.0.1:8080/` works through the proxy.

## Not built yet

- Approve or decline in the Flutter client: it shows the held answer but has no buttons for it yet.
