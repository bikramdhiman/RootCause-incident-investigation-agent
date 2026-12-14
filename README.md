# RootCause: Incident Investigation Agent

An LLM agent that investigates production alerts the way an on-call engineer would: it queries metrics,
traces, logs and deploy history, tests hypotheses against evidence, and hands back a root-cause report that
links to the proof. Any remediation needs human approval.

It is developed against [TicketingSystem](https://github.com/bikramdhiman/Ticketing-system-), a .NET
microservices platform instrumented with OpenTelemetry, where failures are injected so the agent can be
scored against known causes.

**Status:** Day 2 of 20. Project setup and the telemetry stack (metrics, logs, traces, alerts); no AI yet.
To run the stack, see [the Day 2 note](docs/learning/02-telemetry.md). See [PLAN.md](PLAN.md) for the build plan and
[docs/learning](docs/learning) for one note per day. This README only claims what is built.

## Run
```powershell
python -m uv sync
./scripts/dev.ps1 check
```
Copy `.env.example` to `.env` and fill it in when the agent needs a model (Day 5).
