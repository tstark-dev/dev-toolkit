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

### Phase 0: Check Prior Audit History

Before scanning any code, check `.project/archive/audits/` for recent prior audit cycles:

1. Find the most recent archived directory (e.g., `.project/archive/audits/2026-03-22/`)
2. If it contains `observability.md`, read it
3. Catalog all checked-off items (`- [x]`) — these are resolved findings from the prior cycle
4. **Do not re-flag resolved findings** unless you can demonstrate a genuine regression:
   - The fix was reverted (code changed back to the problematic state)
   - The fix was incorrect (the vulnerability/issue still exists despite the change)
   - A new change reintroduced the same pattern in a different location
5. If no prior audits exist, proceed normally

### Phase 1: Load the Standard

Read and internalize the observability standard before touching any project code:

- Read `standards/observability.md` from dev-toolkit (in your additional working directories)

This is the **sole authority** for what compliance means. Do not invent checks beyond what this document specifies.

### Phase 2: Determine Project Tier

1. Read `.project/project.yaml` — check for `observability.tier` field
2. Check dependency files (`requirements.txt`, `pyproject.toml`, `package.json`) for:
   - `fbnapps-logging` presence
   - Which extras are installed: bare, `[trace-ready]`, or `[traced]`
3. Determine effective tier:
   - Explicit `tier: traced` in project.yaml → **traced**
   - Explicit `tier: standard` in project.yaml → **standard**
   - No tier declared → **undeclared** (assume standard, flag the gap)
4. Check for tier mismatch: if declared as standard but the project makes HTTP calls to other internal services or receives requests as part of a pipeline, flag as potential tier mismatch

### Phase 3: Audit — Standard Tier Checks (all projects)

Run these checks exhaustively across all source files:

**Library usage:**
- Is `fbnapps-logging` in dependencies?
- Is `configure_logging()` or `configure_observability()` called exactly once at startup?
- Are ALL loggers created via `get_logger()`? Grep for `structlog.get_logger()`, `logging.getLogger()`, `logging.basicConfig()` — all are violations
- Is `structlog.configure()` called directly in project code? (violation — the library owns this)

**Log statement hygiene:**
- Grep for f-string log messages: patterns like `log.info(f"`, `log.warning(f"`, `log.error(f"`, `log.debug(f"`, `log.critical(f"`
- Grep for `print()` used for logging (CLI output like help text and user-facing messages are exempt)
- Check for logging full request/response bodies (PII risk)
- Tight-loop logging and log level discipline are covered by `/logging-coverage-audit` — skip here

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
- If the project has NO Alloy pipeline config (no `stage.json` extractions referencing this service's namespace in `/srv/homelab/monitoring/data/alloy/config.alloy`): flag as **MEDIUM** severity — the service logs namespaced context fields but they are never extracted as structured metadata. This is the **project's responsibility** to fix, even though the config file lives in the homelab repo. If `/srv/homelab` is an additional working directory, make the change there directly. If not, include the exact `stage.json` extraction config needed in the remediation plan so the user can apply it. Reference: `standards/observability.md` Namespaced Context Fields section
- If the project has a corresponding Alloy pipeline config, cross-reference the `stage.json` expressions for `context.*` extractions against the actual log output structure — flag any mismatch where Alloy expects nested fields but the project logs them flat
- Flat context fields are MEDIUM severity — they silently break structured metadata extraction in the ingestion pipeline

**Security:**
- PII-in-logs scanning (passwords, API keys, tokens, secrets, etc.) is covered by `/security-audit` — skip here
- Check for unsanitized user input reaching log messages (structural concern — user input should be passed as structured fields, not interpolated into message strings)

### Phase 4: Audit — Traced Tier Checks (traced projects only)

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

### Phase 5: Field Usage Report

Catalog all structured fields used in log statements across the project:

1. **Known fields:** Fields that match the standard's schema (required, auto-injected, optional groups)
2. **Unknown fields → context:** Fields that will be pushed to the `context` sub-dict by schema enforcement. List each with approximate frequency count
3. **Promotion candidates:** Unknown fields used 5+ times across the codebase that may warrant adding to the schema

### Phase 6: Present Report (Conversation Only)

Display the full report **in the conversation** — do NOT write it to disk. Include:

- Project info (tier, library, extras)
- Compliance summary table (all checks with status and notes)
- Findings by severity (CRITICAL/HIGH/MEDIUM/LOW) with each finding showing: location, issue, standard ref, fix recommendation
- Field usage report (known fields, unknown fields → context, promotion candidates)
- Overall assessment (compliance + tier correctness + summary)

This is the detailed investigative view. The user sees everything here. Only the actionable remediation items persist to disk (Phase 6).

### Phase 7: Write Audit Plan

Create `.project/audits/` if it doesn't exist, then write `.project/audits/observability.md`:

```markdown
# Observability Audit: <project-name>

**Date:** YYYY-MM-DD
**Commit:** <short-sha>
**Assessment:** Compliant | Partial | Non-compliant
**Findings:** N critical, N high, N medium, N low

## Remediation

### CRITICAL
- [ ] [CRITICAL] Description — `file:line` — standard ref — fix guidance
- [ ] ...

### HIGH
- [ ] [HIGH] Description — `file:line` — standard ref — fix guidance
- [ ] ...

### MEDIUM
- [ ] [MEDIUM] Description — `file:line` — fix guidance
- [ ] ...

### LOW
- [ ] [LOW] Description — `file:line` — fix guidance
- [ ] ...
```

Each checklist item must be self-contained: what's wrong, where, and how to fix it. Group related changes together (e.g., all "replace print with logger" changes in one group). Flag items as **[breaking]** if they change log output format or **[high-effort]** if they touch many files.

If the audit found zero actionable findings, still write the file with an empty Remediation section — the summary header records that the audit ran.

## Constraints

- **Report only.** Do not modify any project files during the audit
- **Standard is law.** Every finding must reference a specific requirement from `standards/observability.md`. Do not invent requirements
- **Be exhaustive.** Surface partial compliance — a project using `get_logger()` in 8 of 10 modules is ⚠️ Partial, not ✅ Compliant
- **File and line references required.** Every finding must point to a specific location. "Some files use print()" is not acceptable — list them
- **No false positives on print().** CLI output, user-facing messages, and script output are exempt per the standard. Only flag `print()` that is clearly being used for logging/debugging

## Final Output

After the audit plan is written, end with:

```
next: run /logging-coverage-audit
```
