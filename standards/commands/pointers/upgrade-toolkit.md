# Upgrade Toolkit

**Purpose:** Update project to current dev-toolkit standards. Two-phase: mechanical fixes via `dev upgrade`, then content analysis and suggestions from Claude.

---

## What This Command Does

### Phase 1: Run `dev upgrade`

Execute `/srv/dev/tools/dev-toolkit/bin/dev upgrade` from the project root. This handles all structural fixes:
- Creates missing directories
- Migrates deprecated directories to archive
- Removes deprecated files (backlog.md, session.yaml, schema_version, etc.)
- Fixes .gitignore entries
- Updates templates
- Ensures required keys exist in project.yaml
- Refreshes all command pointers

Read the output. If it reports errors, stop and resolve them before proceeding.

### Phase 2: Content Analysis

After `dev upgrade` completes, perform these judgment-based checks.

#### 2a. Deploy Script

**If `./deploy` exists:**
- Read the script
- Check against the deployment standard compliance checklist:
  - Uses `set -e`?
  - Derives `SCRIPT_DIR` from `BASH_SOURCE`?
  - Accepts `local|dev|prod` + `--no-build|stop|clean`?
  - Stubs unimplemented modes with message + `exit 1`?
  - Uses `docker compose up -d` (not `restart`)?
  - No `ports:` in compose files?
  - Health check uses Traefik URL (not localhost)?
  - Prints log command after deploy?
- Report gaps with specific fix suggestions
- Do NOT auto-modify the script — report only

**If `./deploy` does not exist:**
- Check if `Dockerfile` exists
- If yes: "Deploy script missing. This project has a Dockerfile and likely needs a deploy script. Run `/discovery` or create one manually per the deployment standard."
- If no Dockerfile: "No deploy script or Dockerfile. If this project doesn't need containerized deployment, this is fine."

#### 2b. Observability

Check whether the project meets the observability standard.

**Tier detection:**
- Read `project.yaml` for `observability.tier` (values: `standard` or `traced`)
- If not present: assume standard tier, recommend adding the field

**Standard tier compliance (all projects):**
- Is `structlog` in dependencies (requirements.txt, pyproject.toml, or package.json)?
- Does a logging configuration module exist? (look for files named `logging_config.py`, `observability.py`, or similar in src/)
- If logging config exists: does it use structlog with JSON output?
- Flag `print()` usage in source files — note that CLI output (help text, user-facing messages) is exempt
- Flag `logging.basicConfig()` usage

**Traced tier compliance (if tier is `traced`):**
- Everything from standard tier, plus:
- Is `opentelemetry-api` in dependencies?
- Are OTel SDK packages in dependencies? (`opentelemetry-sdk`, `opentelemetry-exporter-otlp-proto-http`)
- Are instrumentation packages present for the framework in use? (e.g., `opentelemetry-instrumentation-fastapi`)
- Is there a TracerProvider configuration?
- Is the trace-context structlog processor present?

**Severity calibration:**
- Missing structlog entirely (no structured logging at all) → **HIGH**
- Traced tier project missing OTel SDK or trace-context processor → **HIGH** (these are required for traced tier)
- Standard tier project without structlog JSON output configured → **MEDIUM**
- Standard tier project without opentelemetry-api → not a finding (it's optional for standard tier)
- print() usage for actual logging (not CLI output) → **MEDIUM**
- Missing `observability.tier` in project.yaml → **LOW** (recommend adding it)

**Tier mismatch detection:** If a project is standard tier but appears to make HTTP calls to other internal services (grep for internal hostnames like `*.local.fbnapps.com` in source), note: "This project may benefit from traced tier — it appears to communicate with other internal services."

**Recommendations (no severity):**
- Standard tier project adding opentelemetry-api for passive trace-readiness
- Adding `observability.tier` to project.yaml

#### 2c. Testing

Check whether the project meets the testing standard.

**Framework and config:**
- Is `pytest` in dependencies (requirements.txt, pyproject.toml)?
- Does `pyproject.toml` have `[tool.pytest.ini_options]` with `addopts = "-m ''"` and marker definitions?
- Does a root `conftest.py` exist with marker registration?

**Coverage config:**
- Is `pytest-cov` in dependencies?
- Does `[tool.coverage.report]` have `fail_under = 85`?

**Marker compliance (sampling):**
- Scan test files for test functions/classes — do they have `@pytest.mark.unit` or `@pytest.mark.integration`?
- Check a representative sample (up to 5 test files), not every file

**Required dependency:**
- Is `pytest-mock` in dependencies? (required for all projects)

**Severity calibration:**
- No pytest in dependencies → **HIGH**
- No `conftest.py` with marker registration → **HIGH**
- No `addopts = "-m ''"` in pytest config → **HIGH** (bare pytest would run unmarked tests)
- Tests without markers (in sampled files) → **MEDIUM**
- Missing `pytest-cov` or coverage config → **MEDIUM**
- Missing `pytest-mock` → **LOW**

#### 2d. Project YAML Content

Read `.project/project.yaml` and check for stale or incorrect content:

- **Machine names:** Flag `machine_11`, `machine_12`, `machine_13` — suggest `m11`, `m12`, `m13`
- **Old deployment format:** Flag `deployments:` with `target:`, `dev_port:` keys (old format) — suggest migration to current format with `traefik_hostname` pattern
- **Missing observability block:** If not present, suggest adding:
  ```yaml
  observability:
    tier: standard  # or traced if project participates in cross-service communication
  ```

Present suggested edits and ask for approval before making changes.

#### 2e. CLAUDE.md

Read the project's `CLAUDE.md` and check:

- Does it reference commands that no longer exist? (`/project-status`, `/generate-docs`)
- Does it reference commands that now exist but aren't listed? (`/planning`, `/continue-build`, `/frontend`)
- Does the workflow section match the current lifecycle? (discovery → planning → build → continue-build → checkpoint → code-review)
- Is it still the unmodified seed template? If so, suggest updating based on what the project actually is.

Suggest specific edits. For projects with substantial custom content in CLAUDE.md, be careful to preserve project-specific sections while updating the command list and workflow.

#### 2f. Unknown Directories

Scan `.project/` for directories not listed in `project-structure.yaml`:

```bash
# Find non-standard dirs in .project/
find .project -maxdepth 1 -type d | sort
```

For each unknown directory (not in required or deprecated lists):
- Note it in the report
- Ask: "Not in standard structure — is this project-specific, or should it be removed/archived?"

Do not auto-remove. These may be intentional.

### Phase 3: Present Report (Conversation Only)

Display the full upgrade report **in the conversation** — do NOT write the detailed report to disk. Include:

- Structural changes from `dev upgrade` (summary of what was created/migrated)
- Deploy script conformance status + gaps
- Observability compliance status + gaps
- Testing compliance status + gaps
- Project YAML suggested edits
- CLAUDE.md suggested updates
- Non-standard directories found

### Phase 4: Write Audit Plan

If Phase 2 produced any findings, create `.project/audits/` if it doesn't exist, then write `.project/audits/upgrade.md`:

```markdown
# Upgrade Audit: <project-name>

**Date:** YYYY-MM-DD
**Commit:** <short-sha>
**Assessment:** Current | Needs Updates | Significant Gaps
**Findings:** N high, N medium, N low

## Remediation

### HIGH
- [ ] [HIGH] Description — fix guidance
- [ ] ...

### MEDIUM
- [ ] [MEDIUM] Description — fix guidance
- [ ] ...

### LOW
- [ ] [LOW] Description — fix guidance
- [ ] ...
```

Each checklist item must be self-contained: what's wrong and how to fix it. Group related changes together. Flag items as **[breaking]** if they change behavior or **[high-effort]** if they touch many files.

If Phase 2 found zero issues (fully compliant), do NOT create the file — no audit plan means nothing to remediate.

Do NOT ask the user which suggestions to apply. The findings go into the audit plan for `/resolve-audits` to handle.

---

## Error Handling

**If `dev upgrade` fails:**
- Show the error output
- Do not proceed to Phase 2

---

## Important

- **Two-phase design:** `dev upgrade` handles structure, this command handles content
- **Non-destructive:** All content changes are suggestions presented for approval
- **Idempotent:** Safe to run multiple times — `dev upgrade` is idempotent, and content checks just re-evaluate
- **Commands always refreshed:** `dev upgrade` wipes and regenerates all command pointers every run
- **Git is your safety net:** Use `git diff` to review all changes before committing
