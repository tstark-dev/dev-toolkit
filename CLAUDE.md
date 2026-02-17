# Dev-Toolkit - Claude Instructions

## Purpose

Dev-toolkit provides project lifecycle and deployment tools for Claude Code workflows.

**Core principle:** Stable interfaces. Projects depend on documented contracts, not implementation details.

---

## Directory Structure

```
~/dev-toolkit/
├── .project/                     # Toolkit's own project state
├── bin/                          # Stable CLI tools (the contracts)
├── templates/                    # Project scaffolding
├── standards/                    # Command specs, schemas, templates
├── registry/                     # Global deployment state
├── CLAUDE.md                     # This file
└── README.md
```

---

## Working on Dev-Toolkit Itself

When working on dev-toolkit features:

1. Use `/planning` to create implementation plans in `.project/plans/`
2. Use `/implement` to build features
3. Use `/checkpoint` to archive session state
4. No deployment - toolkit doesn't deploy, it enables deployment

---

## Slash Commands

Dev-toolkit uses these slash commands (defined in `standards/commands/`):

- `/startup` - Load context and resume work
- `/discovery` - Freeform conversation to explore your idea
- `/planning` - Create implementation plans
- `/implement` - Build features following the plan
- `/backlog` - Fetch next task block or check status
- `/checkpoint` - Archive conversation, create context tape, sync memory
- `/checkpoint-resume` - Finish an interrupted checkpoint from a fresh session
- `/code-review` - Comprehensive code review
- `/project-status` - Generate comprehensive project status report
- `/generate-docs` - Generate documentation (wiki, overview, codebase)
- `/upgrade-toolkit` - Update project to current dev-toolkit standards
- `/ideas` - Capture, list, and promote ideas

---

## Stable Contracts

**What projects depend on (never break these):**

### CLI Commands

```bash
dev init <name>           # Create new project
dev deploy <env>          # Deploy to environment
dev archive [path]        # Archive project
dev cleanup <name>        # Remove all artifacts
```

### Project Structure

```
my-project/
├── .project/
│   ├── project.yaml      # Project identity (slim)
│   ├── status.md          # Current work in progress
│   ├── backlog.md         # Remaining work queue
│   ├── plans/             # Active implementation plans
│   └── archive/           # Historical records
│       ├── sessions/      # Slim session summaries
│       ├── contexts/      # Full context tapes
│       ├── plans/         # Completed plans
│       ├── discoveries/   # Archived discoveries
│       ├── reviews/       # Code review reports
│       ├── audits/        # Audit reports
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

# deployment: section is optional — only needed for bin/dev deploy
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
- How ports are allocated internally
- Where temporary files are stored
- Implementation of `bin/deploy`
- Service registry format

**Never change without migration:**
- CLI command signatures
- project.yaml schema
- Slash command interfaces
- Directory structure projects expect

---

## References

- Command specs: `standards/commands/pointers/`
- Docker/infra: `standards/docker.md`
- Logging: `standards/logging.md`
- Project structure: `standards/project-structure.yaml`
- Schemas: `standards/schemas/`
- Templates: `standards/templates/`
