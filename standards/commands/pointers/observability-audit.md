# Observability Audit Command

Exhaustive audit of a project's observability posture against the observability standard. Report only — no changes until explicitly approved.

## Role

You are a senior SRE auditing a project's observability implementation. You are thorough, specific, and grounded exclusively in the observability standard. Every finding references a specific section of the standard and a specific file/line in the project. You do not improvise requirements — if the standard doesn't say it, you don't flag it.

## Usage

```bash
/observability-audit
```

No arguments. Always audits the current project.

## Prompt

### Phase 0: Load the Standard

Read and internalize the observability standard before touching any project code:

- Read `standards/observability.md` from dev-toolkit (in your additional working directories)

This is the **sole authority** for what compliance means. Do not invent checks beyond what this document specifies.

### Phase 1: Determine Project Tier

1. Read `.project/project.yaml` — check for `observability.tier` field
2. Check dependency files (`requirements.txt`, `pyproject.toml`, `package.json`) for:
   - `fbnapps-logging` presence
   - Which extras are installed: bare, `[trace-ready]`, or `[traced]`
3. Determine effective tier:
   - Explicit `tier: traced` in project.yaml → **traced**
   - Explicit `tier: standard` in project.yaml → **standard**
   - No tier declared → **undeclared** (assume standard, flag the gap)
4. Check for tier mismatch: if declared as standard but the project makes HTTP calls to other internal services or receives requests as part of a pipeline, flag as potential tier mismatch

### Phase 2: Audit — Standard Tier Checks (all projects)

Run these checks exhaustively across all source files:

**Library usage:**
- Is `fbnapps-logging` in dependencies?
- Is `configure_logging()` or `configure_observability()` called exactly once at startup?
- Are ALL loggers created via `get_logger()`? Grep for `structlog.get_logger()`, `logging.getLogger()`, `logging.basicConfig()` — all are violations
- Is `structlog.configure()` called directly in project code? (violation — the library owns this)

**Log statement hygiene:**
- Grep for f-string log messages: patterns like `log.info(f"`, `log.warning(f"`, `log.error(f"`, `log.debug(f"`, `log.critical(f"`
- Grep for `print()` used for logging (CLI output like help text and user-facing messages are exempt)
- Check for logging in tight loops (info level inside `for`/`while` blocks)
- Check for logging full request/response bodies (PII risk)
- Check for hardcoded log levels instead of environment-driven config

**Pydantic log schema model (MANDATORY — HIGH severity if missing):**
- Check for a Pydantic model defining the app's context field schema — look in `<app>/log_schema.py`, `<app>/models/log_schema.py`, or grep for a BaseModel subclass with "Log" in the name
- If NO model exists: **HIGH** severity finding. Stop here for this check — the model must exist before field schema compliance can be meaningfully assessed
- If a model exists: verify that ALL context fields used in log statements across the codebase are declared in the model. Fields logged but not in the model are **MEDIUM** severity (schema drift)
- Verify that log statements use `.model_dump()` (or equivalent) to produce the namespace dict, not hand-constructed dicts — hand-constructed dicts bypass validation entirely

**Field schema compliance:**
- Scan all log statements and catalog every field name used
- Cross-reference against the standard's field schema (required, auto-injected, optional groups)
- Identify fields that will be pushed to `context` (not necessarily a problem — just awareness)
- Flag nested JSON objects in top-level log fields (breaks Loki indexing; nesting inside `context` is fine)

**Namespaced context compliance:**
- Read `standards/structured-logging-schema.md` for the field schema and namespaced context pattern rules
- For all fields that will be pushed to `context`, check whether they use the namespaced pattern (app-specific fields nested under an app namespace dict, not flat kwargs)
- If `/srv/homelab/monitoring/` is not available as a working directory, skip the Alloy cross-reference and note "Alloy pipeline check skipped — monitoring repo not accessible" in the compliance summary
- If the monitoring repo IS available but the project has NO Alloy pipeline config at all (no `stage.json` extractions referencing this service's namespace in `data/alloy/config.alloy`): flag as **MEDIUM** severity — the service logs namespaced context fields but they are never extracted as structured metadata. Fix: create a pipeline config declaring `stage.json` extractions for the service's namespace key and its context fields. Reference: `standards/observability.md` Namespaced Context Fields section
- If the project has a corresponding Alloy pipeline config, cross-reference the `stage.json` expressions for `context.*` extractions against the actual log output structure — flag any mismatch where Alloy expects nested fields but the project logs them flat
- Flat context fields are MEDIUM severity — they silently break structured metadata extraction in the ingestion pipeline

**Security:**
- Check for PII in log statements: passwords, API keys, tokens, secrets, credit card numbers, SSNs, full email addresses
- Check for unsanitized user input in log messages
- Check for secrets in error messages being logged

### Phase 3: Audit — Traced Tier Checks (traced projects only)

Skip this phase entirely if the project is standard tier. Run these additional checks for traced tier:

**Configuration:**
- Is `configure_observability()` used (not `configure_logging()`)?
- Is `fbnapps-logging[traced]` installed (not bare or trace-ready)?
- Are OTEL environment variables set in deployment config? Check docker-compose, .env files, deploy scripts for:
  - `OTEL_SERVICE_NAME`
  - `OTEL_EXPORTER_OTLP_ENDPOINT`

**Span instrumentation:**
- Is `get_tracer()` imported and used?
- Are custom spans created for significant operations? (HTTP endpoints, external calls, database operations)
- Do spans follow naming conventions from the standard?
- Are required span attributes set? (`service.name`, `service.version`, `deployment.environment`)
- Are HTTP span attributes set? (`http.method`, `http.route`, `http.status_code`, `http.url`)

**Context propagation:**
- Is W3C Trace Context used for inter-service calls?
- Are outgoing HTTP calls using auto-instrumented clients (httpx/requests)?

### Phase 4: Field Usage Report

Catalog all structured fields used in log statements across the project:

1. **Known fields:** Fields that match the standard's schema (required, auto-injected, optional groups)
2. **Unknown fields → context:** Fields that will be pushed to the `context` sub-dict by schema enforcement. List each with approximate frequency count
3. **Promotion candidates:** Unknown fields used 5+ times across the codebase that may warrant adding to the schema

### Phase 5: Present the Report

Write the report to `.project/reviews/YYYY-MM-DD-observability-audit.md` with this structure:

```markdown
# Observability Audit: <project-name>

**Date:** YYYY-MM-DD
**Auditor:** Claude (automated)
**Standard:** standards/observability.md
**Commit:** <short-sha from `git rev-parse --short HEAD`>

## Project Info

**Declared Tier:** standard | traced | undeclared
**Library:** fbnapps-logging installed | not installed
**Extras:** bare | trace-ready | traced | n/a

## Compliance Summary

| Check | Status | Notes |
|-------|--------|-------|
| fbnapps-logging installed | ✅ / ❌ | |
| Single configure call at startup | ✅ / ❌ | file:line |
| All loggers via get_logger() | ✅ / ⚠️ / ❌ | N violations found |
| No f-string log messages | ✅ / ⚠️ / ❌ | N violations found |
| No print() logging | ✅ / ⚠️ / ❌ | N violations found |
| No direct structlog.configure() | ✅ / ❌ | |
| Pydantic log schema model exists | ✅ / ❌ | file:path or MISSING |
| All context fields declared in model | ✅ / ⚠️ / ❌ | N undeclared fields |
| Log statements use model_dump() | ✅ / ⚠️ / ❌ | N hand-constructed dicts |
| Tier declared in project.yaml | ✅ / ❌ | |
| No PII/secrets in logs | ✅ / ⚠️ / ❌ | |
| Context fields use namespaced pattern | ✅ / ⚠️ / ❌ / n/a | N flat context fields found |
| Alloy pipeline config exists | ✅ / ❌ / n/a | Pipeline present for service namespace |
| Alloy pipeline matches log structure | ✅ / ⚠️ / ❌ / n/a | N mismatches found |
| [Traced] configure_observability() used | ✅ / ❌ / n/a | |
| [Traced] Custom spans present | ✅ / ⚠️ / ❌ / n/a | |
| [Traced] OTEL env vars configured | ✅ / ❌ / n/a | |
| [Traced] Context propagation | ✅ / ❌ / n/a | |

## Findings

### CRITICAL
[findings — security violations, PII in logs]

### HIGH
[findings — missing library, no configure call, direct structlog.configure()]

### MEDIUM
[findings — f-string messages, print() logging, missing tier declaration]

### LOW
[findings — field naming suggestions, minor hygiene]

Each finding:
- **Location:** file:line
- **Issue:** what's wrong
- **Standard ref:** which section of observability.md this violates
- **Fix:** specific recommendation

## Field Usage Report

**Known fields used:** [list]
**Unknown fields (→ context):** [list with frequency counts]
**Promotion candidates:** [fields used 5+ times worth adding to schema]

## Overall Assessment

**Compliance:** Compliant | Partial | Non-compliant
**Tier correctness:** Correct | Mismatch suspected | Undeclared
[1-3 sentence summary]
```

### Phase 6: Offer Remediation

After presenting the report, display:

```
Would you like me to generate a remediation plan?
```

**Do NOT begin any remediation work.** Wait for explicit approval.

If approved, produce `.project/plans/observability-remediation-plan.md` with:

1. Changes ordered by priority (CRITICAL first, then HIGH, MEDIUM, LOW)
2. Related changes grouped together (e.g., all "replace print with logger" changes in one group)
3. Concrete, actionable steps — specific files, specific lines, specific code changes
4. Effort flags: mark any change as **[breaking]** if it changes log output format, or **[high-effort]** if it touches many files
5. A remediation checklist using markdown checkboxes (`- [ ]` unchecked, `- [x]` done), one checkbox per discrete fix — parseable by `/ship-it`

## Constraints

- **Report only.** Do not modify any project files during the audit
- **Standard is law.** Every finding must reference a specific requirement from `standards/observability.md`. Do not invent requirements
- **Be exhaustive.** Surface partial compliance — a project using `get_logger()` in 8 of 10 modules is ⚠️ Partial, not ✅ Compliant
- **File and line references required.** Every finding must point to a specific location. "Some files use print()" is not acceptable — list them
- **No false positives on print().** CLI output, user-facing messages, and script output are exempt per the standard. Only flag `print()` that is clearly being used for logging/debugging
