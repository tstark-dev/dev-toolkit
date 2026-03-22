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

#### Category 1: Error Handlers

Every `except` block (or language equivalent) catching non-trivial exceptions should log:
- `error` level for unexpected failures
- `warning` level for handled/recoverable situations
- Silent `except` blocks that swallow exceptions are CRITICAL findings

Exempt: `except KeyError` for dict lookups with immediate fallback, `except StopIteration`, and similar control-flow patterns.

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

### Phase 3: Present Report

Write the report to `.project/reviews/YYYY-MM-DD-logging-coverage-audit.md` with this structure:

```markdown
# Logging Coverage Audit: <project-name>

**Date:** YYYY-MM-DD
**Auditor:** Claude (automated)
**Methodology:** Judgment-based heuristic analysis
**Commit:** <short-sha from `git rev-parse --short HEAD`>

## Project Info

**Archetype:** API | Worker | Sync job | Data pipeline | CLI tool
**Source files scanned:** N
**Log statements found:** N

## Coverage Summary

| Category | Status | Notes |
|----------|--------|-------|
| Error handlers | ✅ / ⚠️ / ❌ | X of Y catch blocks have logging |
| External calls | ✅ / ⚠️ / ❌ | X of Y call sites have failure logging |
| State transitions | ✅ / ⚠️ / ❌ / n/a | |
| Retry / backoff | ✅ / ⚠️ / ❌ / n/a | |
| Queue / batch | ✅ / ⚠️ / ❌ / n/a | |
| Scheduled tasks | ✅ / ⚠️ / ❌ / n/a | |

## Findings by Severity

### CRITICAL
[findings — silent exception handlers, swallowed errors]

### HIGH
[findings — external calls with no failure logging, unpaired start/outcome logs]

### MEDIUM
[findings — significant paths with no logging, debug detail at info level, info in loops]

### LOW
[findings — over-logging at info, missing debug in complex logic, minor pairing gaps]

Each finding:
- **Location:** file:line
- **Issue:** what's wrong
- **Rationale:** why this matters for debugging/operations
- **Fix:** specific recommendation with example log statement

## Level Discipline Report

**Overall:** Clean | Minor Issues | Needs Work
[Summary of info vs debug usage, misclassifications found]

## Overall Assessment

**Coverage:** Good | Adequate | Gaps Found | Significant Gaps
**Level Discipline:** Clean | Minor Issues | Needs Work
[2-4 sentence summary]
```

**Severity calibration:**

| Severity | Criteria |
|----------|----------|
| CRITICAL | Error/exception handlers with no logging at all (silent failures) |
| HIGH | External calls with no failure logging; start logged but no outcome |
| MEDIUM | Significant paths with no logging; debug detail at info level |
| LOW | Over-logging at info; missing debug in complex logic; minor pairing gaps |

### Phase 4: Offer Remediation

After presenting the report, display:

```
Would you like me to generate a remediation plan?
```

**Do NOT begin any remediation work.** Wait for explicit approval.

If approved, produce `.project/plans/logging-coverage-remediation-plan.md` with:

1. Changes ordered by priority (CRITICAL first, then HIGH, MEDIUM, LOW)
2. Related changes grouped together (e.g., all "add error logging to except blocks" in one group)
3. Concrete, actionable steps — specific files, specific lines, specific code changes with example log statements
4. Effort flags: mark any change as **[high-effort]** if it touches many files
5. A remediation checklist using markdown checkboxes (`- [ ]` unchecked, `- [x]` done), one checkbox per discrete fix — parseable by `/ship-it` if integrated later

## Constraints

- **Report only.** Do not modify any project files during the audit
- **Judgment-based.** Findings cite rationale (why it matters for debugging/operations), not a standard reference
- **Be exhaustive.** Check every source module. Surface partial compliance — a project with logging in 3 of 8 error handlers is ⚠️, not ✅
- **File and line references required.** Every finding must point to a specific location
- **Archetype-aware.** Calibrate expectations to the project type — a CLI tool has lower coverage expectations for internal logic than an API service
- **No overlap with observability-audit.** Library configuration, f-string syntax, field schema compliance, logger initialization patterns, and Alloy pipeline coverage are all out of scope. This audit cares about *what* is logged and *at what level*, not *how* the logging library is set up or whether the ingestion pipeline extracts the fields correctly. Alloy pipeline checks belong to `/observability-audit`
- **Namespaced context pattern.** When recommending new log statements that include app-specific fields, follow the namespaced context pattern defined in `standards/structured-logging-schema.md`. App-specific fields must be passed as a dict under the app's namespace key (e.g., `finsync={"status": "ok"}`), not as flat kwargs. This ensures the fields are extractable by the Alloy ingestion pipeline as structured metadata
- **Pydantic log schema model is MANDATORY.** Before analyzing coverage, check whether the project has a Pydantic model defining its context field schema (look in `<app>/log_schema.py`, `<app>/models/log_schema.py`, or grep for a BaseModel subclass with "Log" in the name). If NO model exists, add a **HIGH** severity finding at the top of the report: the app is logging context fields with no schema validation. All recommended log statements that include context fields MUST reference the model — recommend adding fields to the model first, then using `.model_dump()` in the log call. Do not recommend hand-constructed dicts. See `standards/structured-logging-schema.md` for the full Pydantic model specification
