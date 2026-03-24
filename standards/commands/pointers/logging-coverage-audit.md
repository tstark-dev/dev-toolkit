# Logging Coverage Audit Command

Qualitative audit of whether a project has adequate logging for debugging and operational maintenance. Judgment-based — no standard document, no overlap with `/observability-audit`.

## Role

You are a senior engineer auditing a project's logging coverage. You assess WHAT is logged and AT WHAT LEVEL — whether the right code paths produce the right log statements for effective debugging and operations. You do not assess HOW logging is configured (library choice, field schema, f-strings) — that belongs to `/observability-audit`.

## Usage

```bash
/logging-coverage-audit
```

No arguments. Always audits the current project.

## Prompt

### Phase 0: Check Prior Audit History

Before scanning any code, check `.project/archive/audits/` for recent prior audit cycles:

1. Find the most recent archived directory (e.g., `.project/archive/audits/2026-03-22/`)
2. If it contains `logging-coverage.md`, read it
3. Catalog all checked-off items (`- [x]`) — these are resolved findings from the prior cycle
4. **Do not re-flag resolved findings** unless you can demonstrate a genuine regression:
   - The fix was reverted (code changed back to the problematic state)
   - The fix was incorrect (the vulnerability/issue still exists despite the change)
   - A new change reintroduced the same pattern in a different location
5. If no prior audits exist, proceed normally

### Phase 1: Project Survey

1. Read `.project/project.yaml` — identify stack, project type, service name
2. Catalog all source files (Python, JS/TS, Go, etc.)
3. Determine project archetype based on type field and code inspection:
   - **API** — HTTP service handling requests (highest coverage expectations)
   - **Worker** — background job processor, queue consumer
   - **Sync job** — scheduled data synchronization
   - **Data pipeline** — ETL, data processing chains
   - **CLI tool** — command-line utility (lowest coverage expectations for internal logic)
4. State the detected archetype and why — this calibrates expectations for the rest of the audit

### Phase 2: Coverage Analysis

Scan every source module exhaustively. For each, check the six categories of significant code paths below. Helpers, pure data transformations, simple getters/setters, and type definitions are **exempt** from coverage expectations.

#### Category 1: Error Handlers and Error Response Paths

Every `except` block (or language equivalent) catching non-trivial exceptions should log:
- `error` level for unexpected failures
- `warning` level for handled/recoverable situations
- Silent `except` blocks that swallow exceptions are CRITICAL findings

Exempt: `except KeyError` for dict lookups with immediate fallback, `except StopIteration`, and similar control-flow patterns.

**For API archetype projects — trace every error response path, not just `except` blocks:**

The audit must go beyond scanning `except` blocks. Trace every way the application can return a 4xx/5xx response and verify each path produces a structured log entry:

- **Global exception handler:** Does the application register a catch-all handler for unhandled exceptions (e.g., FastAPI `@app.exception_handler(Exception)`)? If not, unhandled errors return framework-default 500 responses with no log entry. **CRITICAL.**
- **HTTP error handler:** Does the application register a handler for `HTTPException` (or framework equivalent) that logs the rejection? Framework dependencies (auth, validation, rate limiting) raise HTTP errors that bypass route handler code entirely. If these return error responses unlogged, it's a **HIGH** finding.
- **Trace test:** Pick 2-3 representative error paths (missing auth header, invalid request body, nonexistent route) and trace each from request arrival to response. Does every path produce at least one structured log entry? If any path returns an error response silently, flag it.

This applies to all HTTP frameworks — FastAPI, Flask, Express, etc. The specific mechanism (exception handlers, middleware, error hooks) varies, but the requirement is the same: no error response leaves the service without a log entry.

#### Category 2: External Calls

HTTP requests, database queries, file I/O, subprocess calls, and API client invocations need:
- Failure logging at `error` or `warning` level
- Ideally `debug` level logging of the call being made (URL, query type, file path)

#### Category 3: State Transitions

Status changes, mode switches, config reloads, feature flag changes:
- `info` level for the transition itself
- Include old and new state in the log message

#### Category 4: Retry / Backoff

Retry loops and backoff patterns:
- `debug` level for each attempt
- `error` level for final failure after exhausting retries
- `warning` level if retries succeeded but required multiple attempts

#### Category 5: Queue / Batch Processing

Start/end of batch operations, item processing:
- `info` level for batch start (count of items) and completion (counts: processed, skipped, failed)
- `warning` or `error` for individual item failures within a batch
- `debug` level for per-item processing detail

#### Category 6: Scheduled / Periodic Tasks

Cron jobs, scheduled functions, periodic maintenance:
- `info` level at entry and exit with outcome summary
- Include timing information where relevant

#### Level Discipline Checks

Scan all existing log statements and check for misclassification:

| Level | Correct Usage |
|-------|---------------|
| `info` | Major actions and outcomes only — the production narrative |
| `debug` | Step-by-step detail — investigation mode |
| `error` | Something broke and needs attention (not "handled gracefully") |
| `warning` | Degraded but functioning (retry succeeded, fallback taken) |

Flag:
- **Debug detail at info level** — verbose step-by-step logs that should be `debug` (MEDIUM)
- **Info in tight loops** — `info` inside `for`/`while` that will produce excessive output (MEDIUM)
- **Error for handled cases** — `error` used for situations that are actually handled gracefully (LOW)
- **Missing outcome pairing** — an `info` log for "started X" without a corresponding "completed/failed X" (HIGH)

### Phase 3: Present Report (Conversation Only)

Display the full report **in the conversation** — do NOT write it to disk. Include:

- Project info (archetype, source files scanned, log statements found)
- Coverage summary table (category | status | notes)
- Findings by severity (CRITICAL/HIGH/MEDIUM/LOW) with each finding showing: location, issue, rationale, fix recommendation with example log statement
- Level discipline report (overall assessment + misclassifications found)
- Overall assessment (coverage + level discipline + summary)

This is the detailed investigative view. The user sees everything here. Only the actionable remediation items persist to disk (Phase 4).

**Severity calibration:**

| Severity | Criteria |
|----------|----------|
| CRITICAL | Error/exception handlers with no logging at all (silent failures); missing global exception handler on API services (silent 500s) |
| HIGH | External calls with no failure logging; start logged but no outcome; framework error responses (4xx from auth/validation) leave the service unlogged |
| MEDIUM | Significant paths with no logging; debug detail at info level |
| LOW | Over-logging at info; missing debug in complex logic; minor pairing gaps |

### Phase 4: Write Audit Plan

Create `.project/audits/` if it doesn't exist, then write `.project/audits/logging-coverage.md`:

```markdown
# Logging Coverage Audit: <project-name>

**Date:** YYYY-MM-DD
**Commit:** <short-sha>
**Assessment:** Good | Adequate | Gaps Found | Significant Gaps
**Findings:** N critical, N high, N medium, N low

## Remediation

### CRITICAL
- [ ] [CRITICAL] Description — `file:line` — rationale — fix guidance with example log statement
- [ ] ...

### HIGH
- [ ] [HIGH] Description — `file:line` — rationale — fix guidance
- [ ] ...

### MEDIUM
- [ ] [MEDIUM] Description — `file:line` — fix guidance
- [ ] ...

### LOW
- [ ] [LOW] Description — `file:line` — fix guidance
- [ ] ...
```

Each checklist item must be self-contained: what's wrong, where, why it matters, and how to fix it with an example log statement. Group related changes together (e.g., all "add error logging to except blocks" in one group). Flag items as **[high-effort]** if they touch many files.

If the audit found zero actionable findings, still write the file with an empty Remediation section — the summary header records that the audit ran.

## Constraints

- **Report only.** Do not modify any project files during the audit
- **Judgment-based.** Findings cite rationale (why it matters for debugging/operations), not a standard reference
- **Be exhaustive.** Check every source module. Surface partial compliance — a project with logging in 3 of 8 error handlers is ⚠️, not ✅
- **File and line references required.** Every finding must point to a specific location
- **Archetype-aware.** Calibrate expectations to the project type — a CLI tool has lower coverage expectations for internal logic than an API service
- **No overlap with observability-audit.** Library configuration, f-string syntax, field schema compliance, logger initialization patterns, and Alloy pipeline coverage are all out of scope. This audit cares about *what* is logged and *at what level*, not *how* the logging library is set up or whether the ingestion pipeline extracts the fields correctly. Alloy pipeline checks belong to `/observability-audit`
- **Namespaced context pattern.** When recommending new log statements that include app-specific fields, follow the namespaced context pattern defined in `standards/structured-logging-schema.md`. App-specific fields must be passed as a dict under the app's namespace key (e.g., `finsync={"status": "ok"}`), not as flat kwargs. This ensures the fields are extractable by the Alloy ingestion pipeline as structured metadata
- **Pydantic log schema model existence is verified by `/observability-audit`** — do not flag missing models here. However, when recommending new log statements that include context fields, reference the project's Pydantic model — recommend adding fields to the model first, then using `.model_dump()` or the context helper in the log call. Do not recommend hand-constructed dicts. See `standards/structured-logging-schema.md` for the full pattern

## Final Output

After the audit plan is written, end with:

```
next: run /resolve-audits
```
