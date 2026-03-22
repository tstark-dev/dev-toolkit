# Log Coverage Audit: Exception Propagation Analysis

## Problem

The current logging coverage audit checks whether error/degraded paths have a log statement at the point of failure. But this misses a critical distinction: **does the exception get caught and logged upstream, or does it escape the application entirely?**

In a review of `financial-sync`, we found 16 unlogged `raise` statements. Naively, all 16 look like gaps. But tracing the call chains revealed that 12 of them bubble up into `try/except` blocks that call `logger.exception()` — meaning they're already covered. Only 4 were genuinely unlogged: `RuntimeError("Server not initialized")` in FastAPI endpoint handlers, where the exception is swallowed by the framework's default 500 handler with zero application-level logging.

## What We Found

### False positives (logged upstream)
- `config.py` — `ValueError` and `FileNotFoundError` from config loading. These propagate to `commands.py` where `cmd_sync()`, `cmd_status()`, and `cmd_serve()` all have top-level `try/except Exception` blocks with `logger.exception()`.
- `teller/client.py` — `TellerError` from `__init__()`, `fetch_accounts()`, `fetch_transactions()`. These propagate through `teller_aggregator.sync()` into `sync.py` which catches all exceptions per-aggregator with `logger.exception("aggregator_failed")`.
- `simplefin.py` — `SimpleFINError` from `__init__()` and `claim_token()`. Same pattern — caught by `sync.py` or `cmd_claim()`.
- `db.py` — `RuntimeError` from upsert methods. Caught by `sync.py`'s per-aggregator handler.
- `aggregators/factory.py` — `ValueError` for unknown aggregator. Caught by `sync.py`.

### True positives (genuinely unlogged)
- `server.py` — 4 instances of `RuntimeError("Server not initialized")` in `/health`, `/status`, `/sync` endpoints and the gating check helper. These are raised inside FastAPI route handlers with no `try/except`. FastAPI catches them and returns HTTP 500, but the application never logs them. From an observability perspective, the server is broken and nobody knows.

## Why This Matters

The distinction is between **locally unlogged** and **globally unlogged**. A `raise` without a preceding log statement is only a real gap if:
1. No upstream caller catches and logs it, OR
2. The exception crosses a framework boundary (FastAPI, Flask, Celery, etc.) where the framework's default handler swallows it without application-level logging

Case 2 is the dangerous one. Framework default handlers typically return a generic error response but don't write to the application's structured log pipeline. The error never reaches Grafana/Loki/whatever the team monitors.

## How to Detect This

The audit needs a two-pass approach:

### Pass 1: Identify unlogged raise/error paths
Same as current behavior — find every `raise`, `sys.exit(1)`, error return, etc. that doesn't have a log statement immediately preceding it. This produces candidates.

### Pass 2: Trace exception propagation
For each candidate, determine if it's caught upstream:

1. **Identify the caller chain.** Walk up from the function containing the `raise` through its callers until you reach either:
   - A `try/except` that catches the exception type (or `Exception`) and has a log statement — mark as **covered**
   - A framework entry point (route handler, task handler, CLI entry point) with no wrapping `try/except` — mark as **unlogged gap**
   - The top of the call stack with no handler — mark as **unlogged gap**

2. **Framework boundaries are the key signal.** These are the most common source of silently swallowed exceptions:
   - FastAPI/Flask route handlers (framework returns 500)
   - Celery/RQ task handlers (framework logs but not to app pipeline)
   - Signal handlers, middleware, background threads

3. **Catch-all handlers need scrutiny.** A `try/except Exception` that does `pass` or `return error_response` without logging is worse than no handler — it actively suppresses the error.

### What to flag

The audit should report three categories:

- **UNLOGGED**: Exception reaches a framework boundary or top of stack with no application log. This is a real gap.
- **FRAMEWORK-HANDLED**: Exception is caught only by framework default handler. Likely a gap depending on whether framework logs feed into the monitoring pipeline.
- **COVERED**: Exception is caught and logged by application code upstream. Not a gap — no action needed.

Current audit only distinguishes "has log before raise" vs "doesn't have log before raise." The new audit should distinguish all three categories above.

## Implementation Notes

- The caller chain analysis doesn't need to be perfect. Static analysis can cover most cases by following function calls within the same package.
- Framework entry points can be detected by decorators: `@app.get`, `@app.post`, `@celery.task`, `@click.command`, etc.
- For Python specifically, `logger.exception()` in a catch block is the strongest signal of coverage — it logs the full traceback at ERROR level.
- Watch for catch blocks that re-raise (`except Exception: logger.exception(...); raise`) — these are logged AND propagate further. The first log point in the chain is sufficient.
