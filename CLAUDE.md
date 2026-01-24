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
├── standards/                    # Command specs & contracts
├── docs/                         # Documentation
├── registry/                     # Global deployment state
├── CLAUDE.md                     # This file
└── README.md
```

---

## Working on Dev-Toolkit Itself

When working on dev-toolkit features:

1. Use `/planning` to create implementation plans in `.project/plans/`
2. Use `/implement` to build features
3. Update `.project/session.yaml` as you work
4. No deployment - toolkit doesn't deploy, it enables deployment

---

## Slash Commands

Dev-toolkit uses these slash commands (defined in `standards/commands/`):

- `/startup` - Load context and resume work
- `/discovery` - Freeform conversation to explore your idea
- `/planning` - Create implementation plans
- `/implement` - Build features following the plan
- `/backlog` - Fetch next task block or check status
- `/checkpoint` - Archive conversation and create summary
- `/code-review` - Comprehensive code review
- `/project-status` - Generate comprehensive project status report
- `/generate-onboarding` - Create CLAUDE_START_HERE.md context document
- `/audit-toolkit` - Analyze drift between project and dev-toolkit standards
- `/migrate-toolkit` - Interactively update project to current toolkit standards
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
│   ├── plans/            # Implementation plans
│   ├── sessions/         # Session handoffs
│   ├── reviews/          # Code review reports
│   ├── discoveries/      # Archived discovery docs
│   ├── ideas/            # Captured ideas
│   └── project.yaml      # Project metadata
├── .claude/
│   ├── commands/         # Pointer files to standards
│   ├── hooks/            # Claude hooks
│   └── templates/        # Review checklist, etc.
├── docker-compose.dev.yml
├── docker-compose.prod.yml
├── CLAUDE.md
└── README.md
```

### project.yaml Schema

```yaml
type: <project-type>
name: <project-name>
service_name: <service-name>
created: <date>

deployment:
  protocol: http | grpc
  traefik_hostname: <hostname>
  dev:
    machine: machine_12
    port: <port>
  prod:
    machine: machine_11 | machine_12
    port: <port>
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

- [Architecture Overview](docs/architecture/overview.md)
- [Stable Interfaces](docs/architecture/stable-interfaces.md)
- [CLI Reference](docs/reference/cli-commands.md)
