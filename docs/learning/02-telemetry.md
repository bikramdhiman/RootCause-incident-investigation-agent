# Day 2: the agent's eyes

## What exists now
Metrics, logs, traces and alerts for TicketingSystem, all running natively on localhost.

| Piece | Version | Port | Job |
|---|---|---|---|
| Prometheus | 3.17.0 | 9090 | Scrapes `/metrics` every 5s, evaluates alert rules |
| Alertmanager | 0.35.1 | 9093 | Groups firing alerts and POSTs them to RootCause |
| Loki | 3.7.11 | 3100 | Stores logs |
| Alloy | 1.22.1 | 12345 | Reads the service log files and pushes them to Loki |
| Jaeger | 2.23.0 | 16686 | Traces (TicketingSystem's own) |
| Alert stub | ours | 8000 | Saves each webhook to `data/alerts/` |

```
services --/metrics--> Prometheus --firing--> Alertmanager --webhook--> stub
services --log files--> Alloy --> Loki
services --OTLP--> Jaeger
```

## Get the downloads (fresh clone only)
Unpack the Windows zips from the GitHub releases of `prometheus/prometheus`, `prometheus/alertmanager`,
`grafana/loki` and `grafana/alloy` into `.infra/prometheus`, `.infra/alertmanager`, `.infra/loki` and
`.infra/alloy`. Check each against the release's SHA256 file.

## Run it
TicketingSystem's servers first, then telemetry, then the services:
```powershell
C:\portfolio_projects\Fintech\scripts\start-infra.ps1
```
```powershell
./infra/start-telemetry.ps1
```
In its own terminal, the alert stub:
```powershell
python -m uv run python -m rootcause.api.stub
```
```powershell
./infra/start-services.ps1
```
Stop with `./infra/stop.ps1`.

## Concepts

**RED and USE.** RED describes a service as users feel it: Rate, Errors, Duration. USE describes a resource:
Utilization, Saturation, Errors. [alerts.yml](../../infra/alerts.yml) alerts on RED plus one saturation
signal.

**Alert on symptoms, not causes.** No rule says "Redis is slow". If an alert named the cause, there would be
nothing to investigate, and the eval would be cheating.

**PromQL.** `rate(x_count[1m])` turns an ever-growing counter into a per-second speed. `sum by (service)`
adds series together. `histogram_quantile(0.99, ...)` estimates p99 from histogram buckets; `le` must stay
in the `sum by`, because it is the bucket boundary.

**LogQL.** `{service="booking"} |= "created"`: pick streams by label, then filter lines by text.

**Labels are expensive.** [config.alloy](../../infra/config.alloy) makes only `service` and `level` labels.
A `TraceId` label would create one stream per request.

**Traces.** One booking was one trace through gateway, event-catalog, booking, payment, fake-psp and
notification. The same `TraceId` appears inside the log lines, so the agent can jump from a slow trace to
its logs.

**Names must match.** The agent will join three sources by service name. Jaeger says `event-catalog` and
`fake-psp`, so Prometheus and Loki use the same spellings.

## What the run showed
- One booking found by id in Loki, its trace in Jaeger, and booking's p99 (about 45 ms) in Prometheus.
- Stopping Payment made `ServiceDown(payment)` fire and reach the stub.

## Traps met
- Alloy started without a window thinks it is a Windows service and fails on the Event Log. The config sets
  its log destination to stderr.
- Jaeger 2.23 answers on `/api/v3/...`; the older `/api/services` returns 404. The traces server (Day 7) must
  use v3.
- Alerts also fire for services that are simply not started yet. Start services soon after telemetry, and
  treat start-up alerts as noise.
- A p99 query returns `NaN` when there were no requests in the window. The metrics tool must say "no data",
  not "0".

## Not covered
- Only `ServiceDown` was seen to fire. The latency, error-rate and saturation rules are syntax-checked but
  untested; Day 3's faults will test them.
- Still no Redis spans and no SQL pool metric in TicketingSystem.

## Try this (about 1 hour)
1. Make a booking (Day 7 note in TicketingSystem). Find it in Jaeger, copy the trace id, and find its log
   lines with `{service="booking"} |= "<trace id>"` in Loki.
2. In Prometheus (http://localhost:9090), write a query for requests per second per service.
3. Find the slowest span of your booking.
4. Stop one service and watch the alert move from pending to firing. Why is there a `for:` delay?
5. Write down every query you ran. That list is the first draft of the agent's tools (Days 6 and 7).
