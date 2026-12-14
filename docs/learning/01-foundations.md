# Day 1: what an agent is, and what it will look at

## What exists now
An empty project that installs, lints and tests: the package skeleton, a `Settings` class with the
investigation limits, four tests, and CI. No AI yet, on purpose. The first LLM call is Day 5.

```powershell
python -m uv sync
./scripts/dev.ps1 check
```

## Concepts

**What makes something an agent.** An LLM in a loop that *chooses its next step*: it looks at what it
knows, picks a tool, reads the result, and decides again, until it decides it is done or a limit stops it.
Four parts: model, tools, loop, stopping rule. Take away the choice and you have a workflow.

**Workflow vs agent.**

| | Workflow | Agent |
|---|---|---|
| Who picks the steps | Your code, fixed in advance | The model, at run time |
| Good when | The path is known: "summarise this, then translate" | The path depends on what you find |
| Cost and speed | Predictable | Varies per run |
| Debugging | Read the code | Read the trace of what it chose |

Triage is agent-shaped: if p99 is up, whether you look at Redis, SQL or a deploy next depends on what
the last query showed. But use a workflow wherever the path *is* fixed. Triage (Day 9) will be one
structured LLM call, not a loop.

**Common workflow patterns** you will meet inside the agent: prompt chaining (one call's output is the
next call's input), routing (classify, then send to a specialised path), orchestrator-workers (one call
splits the work, others do the parts), evaluator-optimizer (one call drafts, another critiques; that is
Day 11's Reflect).

**Autonomy vs control.** The more the model decides, the more it can get wrong. RootCause gives the
model full freedom where mistakes are cheap (which read-only query to run next) and none where they are
not: changes run only after a human approves (Day 18). Remember this split for interviews.

**Limits are part of the design** ([config.py](../../src/rootcause/config.py)). A workflow ends when
its code ends. An agent ends when it *thinks* it is done, which may be never. So the limits on steps,
tool calls, cost and time exist from Day 1, and the tests refuse nonsense values like 0 steps.

## Telemetry inventory: what TicketingSystem gives the agent today

| Signal | What exists | Where |
|---|---|---|
| Services | Gateway 5000, EventCatalog 5002, Booking 5003, Payment 5004, Notification 5005, FakePsp 5006 | `launchSettings.json` of each |
| Traces | OpenTelemetry over OTLP to `127.0.0.1:4317`, Jaeger 2.23 UI on 16686. Spans for incoming HTTP, outgoing HTTP, SQL and MassTransit messages | `ServiceDefaults/Observability.cs` |
| Metrics | `/metrics` on every service in Prometheus format: HTTP server and client duration histograms, MassTransit metrics, and counters `ticketing.bookings{result}`, `ticketing.payments{result}`, `ticketing.refunds`, `ticketing.emails` | `Observability.cs`, `TicketingMetrics.cs` |
| Logs | JSON to the console, one object per line, with scopes, so placeholders like `{ReservationId}` are fields | `Observability.cs` |
| Health | `/health` on every service | `Observability.cs` |

**Gaps the agent will hit** (an on-call engineer would hit them too):

| Gap | Why it matters | When it gets fixed |
|---|---|---|
| No Prometheus server or Alertmanager runs: `/metrics` is exposed but nothing scrapes it or fires alerts | No metric history, no alerts | Day 2 (RootCause `infra/`) |
| Logs go to the console only; the services aren't started by a script that saves them | Loki has nothing to read | Day 2 |
| Redis (Garnet) calls aren't traced: there is no StackExchange.Redis instrumentation | In the redis-latency scenario the agent sees slow Booking spans but no Redis span to blame | TicketingSystem change before Day 3 |
| No SQL connection-pool metric | The db-pool scenario only shows up as timeouts in logs | TicketingSystem change before Day 3 |
| No deploy history | The deploys tool (Day 13) has nothing to read | Day 13, from TicketingSystem's git log plus a deploy record written by the chaos script |
| No failure switches yet (TicketingSystem's Day 16) | Nothing to inject | Day 3 |

Check on Day 2: the comment in `Observability.cs` says logs carry the trace id. Confirm a real log line
has `TraceId` in its scopes, because joining logs to traces depends on it.

## Decisions to be able to explain
- **Python 3.13 locally, `requires-python >= 3.12`.** 3.13 is what this laptop has.
- **`scripts/dev.ps1` instead of a Makefile.** There's no `make` on Windows here. CI calls `uv` directly.
- **One package, `src/rootcause/`,** with data folders (`evals/recordings`, `runbooks`, `chaos`) outside
  it. The src layout stops tests from passing by accidentally importing local files instead of the
  installed package.
- **The API key is hidden from `repr`,** so a logged `Settings` object never leaks it. A test checks this.

## Try this (about 1 hour)
1. Run `python -m uv sync` and then `./scripts/dev.ps1 check`.
2. Set `$env:MAX_STEPS = "0"`, run the tests again, and read which test fails and why. Then
   `Remove-Item Env:MAX_STEPS`.
3. Write down 5 alerts you can imagine for TicketingSystem. For each, say whether a fixed script could
   handle it or it needs an agent, and why.
4. Answer: the redis-latency scenario has no Redis span. With only today's signals, how would *you*
   prove Redis is the cause? What would you look at, in what order? Your answer is a first draft of the
   agent's plan.

**Read:** Anthropic, "Building effective agents".
