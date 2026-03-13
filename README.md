# Dev-Toolkit

**Project lifecycle toolkit for Claude Code workflows.**

## What It Does

- **`dev init`** - Create new projects from templates
- **`dev update-schema`** - Migrate project.yaml to latest schema
- **`dev archive`** - Freeze projects for maintenance mode
- **`./deploy`** - Per-project deployment script (see `standards/deployment.md`)

## Philosophy

**Stable interfaces.** Projects depend on documented contracts, not implementation details. The toolkit can evolve internally without breaking existing projects.

**Simple tools.** Bash scripts and Python CLIs. No unnecessary complexity.

**Self-contained.** Everything needed to manage project lifecycle is here. Deployment is self-contained per project — each project owns its own `./deploy` script.

## Quick Start

```bash
# Create a new project
dev init my-api

# Explore the idea, create a plan
/discovery

# Build (Claude exits plan mode and implements directly)
# ...

# Archive the session
/checkpoint

# Deploy (each project has its own deploy script)
./deploy dev
./deploy prod
```

## Documentation

- Standards and specs: `standards/`
- Deployment standard: `standards/deployment.md`
- Command definitions: `standards/commands/pointers/`
- Project structure schema: `standards/project-structure.yaml`

## Status

**In Development** - Fresh rebuild focused on stability and simplicity.
