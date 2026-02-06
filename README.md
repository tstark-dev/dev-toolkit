# Dev-Toolkit

**Project lifecycle and deployment toolkit for Claude Code workflows.**

## What It Does

- **`dev init`** - Create new projects from templates
- **`dev deploy`** - Deploy services to dev/prod environments
- **`dev archive`** - Freeze projects for maintenance mode
- **`dev cleanup`** - Remove all project artifacts

## Philosophy

**Stable interfaces.** Projects depend on documented contracts, not implementation details. The toolkit can evolve internally without breaking existing projects.

**Simple tools.** Bash scripts and Python CLIs. No unnecessary complexity.

**Self-contained.** Everything needed to manage project lifecycle is here.

## Quick Start

```bash
# Create a new project
dev init my-api

# In Claude session, plan it
/planning

# Implement features
/implement

# Deploy to dev
deploy dev

# Deploy to prod
deploy prod
```

## Documentation

- Standards and specs: `standards/`
- Command definitions: `standards/commands/pointers/`
- Project structure schema: `standards/project-structure.yaml`

## Status

**In Development** - Fresh rebuild focused on stability and simplicity.
