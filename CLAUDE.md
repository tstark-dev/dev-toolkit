# Dev-Toolkit - Claude Instructions

## Purpose

Dev-toolkit provides project lifecycle tools for Claude Code workflows.

**Core principle:** Stable interfaces. Projects depend on documented contracts, not implementation details.

---

## Directory Structure

```
/srv/dev/tools/dev-toolkit/
├── .project/                     # Toolkit's own project state
├── bin/                          # Stable CLI tools (the contracts)
├── templates/                    # Project scaffolding
├── standards/                    # Command specs, schemas, templates
├── CLAUDE.md                     # This file
└── README.md
```

---

## Working on Dev-Toolkit Itself

When working on dev-toolkit features:

1. Use `/discovery` to define the feature — plan mode creates the plan automatically
2. Build features (Claude exits plan mode and implements directly)
3. Use `/checkpoint` to archive session state
4. No deployment - toolkit doesn't deploy, it enables deployment

---

## Slash Commands

Dev-toolkit uses these slash commands (defined in `standards/commands/`):

- `/startup` - Load context and resume work
- `/discovery` - Freeform conversation to explore your idea (creates plan automatically)
- `/checkpoint` - Archive conversation, create context tape, sync memory
- `/checkpoint-resume` - Finish an interrupted checkpoint from a fresh session
- `/code-review` - Comprehensive code review
- `/project-status` - Read-only project status dashboard: ideas, features, audit freshness
- `/generate-docs` - Generate documentation (wiki, overview, codebase)
- `/upgrade-toolkit` - Update project to current dev-toolkit standards
- `/frontend` - Load frontend design skill for the session
- `/idea` - Capture an idea with full context (cross-project)
- `/logging-coverage-audit` - Qualitative audit of logging coverage and level discipline
- `/observability-audit` - Audit project observability against the standard
- `/security-audit` - Security audit with static analysis + Claude triage
- `/resolve-audits` - Consolidate remediation plans, execute fixes, archive consumed audits


---

## Stable Contracts

**What projects depend on (never break these):**

### CLI Commands

```bash
dev init <name>           # Create new project
dev upgrade               # Update project to current dev-toolkit standards
dev archive [path]        # Archive project
```

Deployment is handled by each project's own `./deploy` script. See `standards/deployment.md`.

### Project Structure

```
my-project/
├── .project/
│   ├── project.yaml      # Project identity (slim)
│   ├── features/          # Active feature bundles
│   │   └── <slug>/        # One dir per feature
│   │       ├── discovery.md
│   │       ├── plan.md
│   │       ├── todo.md
│   │       └── status     # discovered | planned | in_progress | complete
│   ├── audits/            # Current audit output (archived after /resolve-audits)
│   ├── plans/             # Legacy (nothing writes here anymore)
│   └── archive/           # Historical records
│       ├── sessions/      # Slim session summaries
│       ├── contexts/      # Full context tapes
│       ├── plans/         # Legacy archived plans
│       ├── discoveries/   # Archived discoveries (legacy)
│       ├── features/      # Archived feature bundles
│       ├── reviews/       # Legacy archived reviews
│       ├── audits/        # Archived audit sets (YYYY-MM-DD/ dirs)
│       └── ideas/         # Captured ideas
├── .claude/
│   ├── commands/         # Pointer files to standards
│   ├── hooks/            # Claude hooks
│   └── templates/        # Review checklist, etc.
├── CLAUDE.md
└── README.md
```

### project.yaml Schema

```yaml
schema_version: "2.0"
type: <project-type>
name: <project-name>
service_name: <service-name>
created: <date>

# deployment: section is optional — not used by dev-toolkit itself
```

---

## Design Principles

1. **Backwards compatibility** - Never break existing projects
2. **Simple tools** - Bash + Python, no unnecessary complexity
3. **Clear contracts** - Document what you promise, change internals freely
4. **Self-documenting** - Code should be obvious, comments for why not what

---

## When Making Changes

**Safe to change:**
- Where temporary files are stored
- Internal implementation details of `bin/dev` subcommands

**Never change without migration:**
- CLI command signatures
- project.yaml schema
- Slash command interfaces
- Directory structure projects expect

---

## References

- Command specs: `standards/commands/pointers/`
- Deployment: `standards/deployment.md`
- Docker/infra: `standards/docker.md`
- Logging: `standards/logging.md`
- Security: `standards/security.md`
- Project structure: `standards/project-structure.yaml`
- Schemas: `standards/schemas/`
- Templates: `standards/templates/`
