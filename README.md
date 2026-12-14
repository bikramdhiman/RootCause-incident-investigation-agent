# RootCause: Incident Investigation Agent

An LLM agent that investigates production alerts the way an on-call engineer would: it queries metrics,
traces, logs and deploy history, tests hypotheses against evidence, and hands back a root-cause report that
links to the proof. Any remediation needs human approval.

It is developed against [TicketingSystem](https://github.com/bikramdhiman/Ticketing-system-), a .NET
microservices platform instrumented with OpenTelemetry, where failures are injected so the agent can be
scored against known causes.

> This page describes the full version. The project is under development.

## Problem
When an alert fires, the on-call engineer spends the first half hour on the same routine: open dashboards,
follow traces, search logs, check recent deploys, look for a similar past incident. The work is repetitive,
urgent and driven by evidence, so an agent can do it, provided it proves its conclusions and cannot change
anything on its own.

## Features
| Feature | What it does |
|---|---|
| Alert intake | Receives Alertmanager webhooks, removes duplicates and starts an investigation |
| Autonomous investigation | Plans, queries telemetry through MCP tools and iterates in a ReAct loop |
| Hypothesis testing | Proposes several causes and rejects those the evidence contradicts |
| Incident memory | Finds similar past incidents and runbooks with hybrid search and reranking |
| Root-cause report | Cause, confidence, evidence, rejected hypotheses, timeline and suggested actions |
| Human approval | Restart and rollback run only after a person approves them, and only once |
| Live view | Shows each step as it happens, with the evidence and approve or reject buttons |

## How an investigation works
```
alert -> triage -> recall memory -> plan -> investigate -> reflect -> report
                                               ^              |          |
                                               +--------------+          v
                                             (cause not confirmed)  await approval -> execute
```

## Tool servers (MCP)
| Server | Reads or does | Access |
|---|---|---|
| metrics | Prometheus queries and alerts | read-only |
| traces | Jaeger traces and slowest spans | read-only |
| logs | Loki queries and recurring error patterns | read-only |
| deploys | Recent deploys and what changed | read-only |
| runbooks | Runbooks and past incidents | read-only |
| actions | Restart a service, roll back a deploy | needs approval |

Every tool returns a short summary with an evidence id, so raw logs do not flood the model's context.

## Safety
- Logs and traces are treated as untrusted data, with test cases for prompt injection planted in logs.
- A report must cite evidence gathered in that run; an invented citation is rejected.
- Each investigation has hard limits on steps, tool calls, cost and time.
- Only the actions server can change anything, and it always waits for a person.

## Evaluation
Failures are injected into TicketingSystem (a service down, slow Redis, an exhausted database pool, a poison
message, a bad deploy), and each report is compared with the known cause. Recorded telemetry lets the same
cases run in CI, which fails the build if accuracy drops or cost rises. The results will compare a
single-prompt baseline with the agent on accuracy, evidence precision, injection resistance, cost and time.

## Tech stack
Python, Claude, MCP, LangGraph, FastAPI, SQLite, Qdrant, BM25 and a cross-encoder reranker, Langfuse,
Prometheus, Alertmanager, Loki, Jaeger and GitHub Actions. Everything runs natively, without Docker.

## Run
```powershell
python -m uv sync
./scripts/dev.ps1 check
```
