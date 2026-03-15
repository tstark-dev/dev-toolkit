# Upgrade Toolkit

**Purpose:** Update project to current dev-toolkit standards. Two-phase: mechanical fixes via `dev upgrade`, then content analysis and suggestions from Claude.

---

## What This Command Does

### Phase 1: Run `dev upgrade`

Execute `dev upgrade` from the project root. This handles all structural fixes:
- Creates missing directories
- Migrates deprecated directories to archive
- Removes deprecated files (backlog.md, session.yaml, etc.)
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

Check whether the project meets the observability standard:

**Tier detection:**
- Read `project.yaml` for `observability.tier`
- If not present: default to Tier 1, recommend adding the field

**Tier 1 checks (all projects):**
- Is `structlog` in dependencies (requirements.txt, pyproject.toml, or package.json)?
- Is `opentelemetry-api` in dependencies?
- Does a logging configuration module exist? (look for files named `logging_config.py`, `observability.py`, or similar in src/)
- If logging config exists: does it use structlog with JSON output? Does it have the trace-context processor?
- Flag `print()` usage in source files (quick grep)
- Flag `logging.basicConfig()` usage

**Tier 2 checks (if tier is 2):**
- Are OTel SDK packages in dependencies? (`opentelemetry-sdk`, `opentelemetry-exporter-otlp-proto-http`)
- Are instrumentation packages present for the framework in use? (e.g., `opentelemetry-instrumentation-fastapi`)
- Is there a TracerProvider configuration?

Report findings with severity:
- Missing structlog entirely → HIGH
- Has logging but missing required fields or using print → MEDIUM
- Missing observability.tier in project.yaml → LOW

#### 2c. Project YAML Content

Read `.project/project.yaml` and check for stale or incorrect content:

- **Machine names:** Flag `machine_11`, `machine_12`, `machine_13` — suggest `m11`, `m12`, `m13`
- **Old deployment format:** Flag `deployments:` with `target:`, `dev_port:` keys (old format) — suggest migration to current format with `traefik_hostname` pattern
- **Missing observability block:** If not present, suggest adding:
  ```yaml
  observability:
    tier: 1  # or 2 if project participates in cross-service communication
  ```
- **Stale `schema_version`:** If still present, suggest removing it (no longer used)

Present suggested edits and ask for approval before making changes.

#### 2d. CLAUDE.md

Read the project's `CLAUDE.md` and check:

- Does it reference commands that no longer exist? (`/project-status`, `/generate-docs`)
- Does it reference commands that now exist but aren't listed? (`/planning`, `/continue-build`, `/frontend`)
- Does the workflow section match the current lifecycle? (discovery → planning → build → continue-build → checkpoint → code-review)
- Is it still the unmodified seed template? If so, suggest updating based on what the project actually is.

Suggest specific edits. For projects with substantial custom content in CLAUDE.md, be careful to preserve project-specific sections while updating the command list and workflow.

#### 2e. Unknown Directories

Scan `.project/` for directories not listed in `project-structure.yaml`:

```bash
# Find non-standard dirs in .project/
find .project -maxdepth 1 -type d | sort
```

For each unknown directory (not in required or deprecated lists):
- Note it in the report
- Ask: "Not in standard structure — is this project-specific, or should it be removed/archived?"

Do not auto-remove. These may be intentional.

### Phase 3: Report

Present a combined report:

```
## Upgrade Report: <project-name>

### Structural (dev upgrade)
[paste dev upgrade output summary]

### Deploy Script
[conformance status + gaps]

### Observability
[compliance status + gaps]

### Project YAML
[suggested edits, if any]

### CLAUDE.md
[suggested updates, if any]

### Non-Standard Directories
[list, if any]

### Recommended Actions
1. [highest priority fix]
2. [next fix]
...
```

Ask user which suggestions to apply before making any changes.

---

## Error Handling

**If `dev upgrade` is not available** (dev-toolkit not in PATH):
- Tell the user: "The `dev` command is not available. Add dev-toolkit to your PATH or run from a shell with it configured."
- Provide the manual command: `export PATH="/srv/dev/tools/dev-toolkit/bin:$PATH"`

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
