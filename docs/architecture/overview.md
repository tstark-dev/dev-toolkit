# Dev-Toolkit System Overview

**Last Updated:** 2026-01-14
**Maintenance:** Update when architecture changes, not every session

---

## Purpose & Vision

Dev-toolkit provides **stable CLI interfaces** for project lifecycle management in Claude Code workflows. It automates project initialization, planning workflows, and multi-machine deployment while maintaining backwards compatibility as the implementation evolves.

---

## Architecture Map

```
User
  │
  └─→ bin/dev (orchestrator)
        │
        ├─→ Templates (seed/) ────→ New Project
        │                              │
        ├─→ port-allocator ────────────┼─→ Allocate port
        │                              │
        ├─→ service-registry ──────────┼─→ Track deployment
        │                              │
        ├─→ traefik-config ────────────┼─→ Configure routing
        │                              │
        └─→ docker-compose ────────────┴─→ Deploy container

Project Structure:
  .project/
    ├── project.yaml ──→ Deployment config
    ├── session.yaml ──→ Current state
    ├── plans/ ────────→ Implementation plans
    └── sessions/ ─────→ Session handoffs

  .claude/commands/
    ├── discovery.md ──→ /discovery (explore idea)
    ├── planning.md ───→ /planning (create plan)
    └── implement.md ──→ /implement (execute plan)

State Management:
  ~/.dev-toolkit/ports.json ──────→ Port allocations
  ~/dev-toolkit/registry/services.json ──→ Deployed services
  /mnt/machine11/.../traefik/rules/ ──→ Routing configs
```

---

## Component Quick Reference

### CLI Tools (bin/)
- **dev** - Main orchestrator: init, deploy, archive, cleanup
- **port-allocator** - Allocate ports from machine-specific ranges (8000-8999: prod, 9000-9899: dev)
- **service-registry** - Track deployed services globally across machines/environments
- **traefik-config** - Generate Traefik YAML routing configs (HTTP/gRPC)
- **claude-start** - Smart launcher: detects venvs, loads custom prompts

### Standards (standards/commands/)
- **discovery.md** - Spec for /discovery command (explore project idea)
- **planning.md** - Spec for /planning command (create implementation plans)
- **implement.md** - Spec for /implement command (execute approved plans)

### Templates (templates/)
- **seed/** - Minimal starter template with .project/, .claude/, docker-compose files

### State Files
- **project.yaml** - Project metadata + deployment config (type, ports, machines)
- **session.yaml** - Current session state (mode, focus, decisions, blockers)
- **ports.json** - Global port allocation registry
- **services.json** - Global service deployment registry

---

## Key Design Principles

1. **Stable interfaces** - CLI signatures and schemas never break (change internals freely)
2. **Backwards compatibility** - Existing projects always work after toolkit updates
3. **Simple tools** - Bash + Python, minimal dependencies, no unnecessary frameworks
4. **Self-documenting** - Code is obvious, comments explain "why" not "what"

---

## Typical Workflow

```
1. dev init my-project
   └─→ Creates project from seed template
   └─→ Initializes .project/ structure
   └─→ Creates GitHub repo (optional)

2. /discovery (in project dir)
   └─→ Explores what you're building
   └─→ Determines project type, tech stack
   └─→ Updates project.yaml with deployment config

3. /planning
   └─→ Creates implementation plan in .project/plans/
   └─→ Gets user approval

4. /implement
   └─→ Executes approved plan
   └─→ Updates session.yaml

5. dev deploy dev
   └─→ Allocates port (first time)
   └─→ Registers service
   └─→ Configures Traefik
   └─→ Deploys container
```

---

## Machine Configuration

- **machine_11** (192.168.1.11) - Production Docker host, ports 8000-8999
- **machine_12** (192.168.1.12) - Development/GPU workstation, ports 9000-9899

---

## When to Read Deep-Dive

**Read `.project/system-deep-dive.md` when you need:**
- Detailed component implementation details
- Data flow diagrams and integration points
- Complete deployment flow step-by-step
- Schema specifications (project.yaml, session.yaml, registries)
- Current implementation status vs. roadmap
- Real-world usage examples

**Specific sections:**
- Section 2: Component details (CLI tools, file formats, algorithms)
- Section 3: Deployment system (port allocation, service registry, Traefik)
- Section 4: Slash command workflows (discovery/planning/implement in depth)
- Section 5: Session management (project.yaml and session.yaml schemas)
- Section 6: Integration points (Docker, GitHub, SSH, Traefik)
- Section 7: Implementation status and roadmap

---

## Quick File Reference

### Configuration
- `config/machines.yaml` - Machine definitions (host, ports, paths)
- `.claude/settings.json` - Toolkit permissions

### Documentation
- `docs/architecture/deployment-system.md` - Deployment architecture
- `docs/architecture/port-allocation.md` - Port allocation strategy
- `CLAUDE.md` - Toolkit instructions for Claude
- `README.md` - Project overview

### Active State
- `.project/session.yaml` - Current session (read this first!)
- `.project/project.yaml` - Toolkit's own metadata
- `registry/services.json` - Currently deployed services (1 service live)
- `~/.dev-toolkit/ports.json` - Port allocations (1 port allocated)

---

## Current Status Summary

**Working:** Project init, port allocation, service registry, Traefik config, local deployment (machine_12), complete slash command workflow

**In Progress:** Remote SSH deployment (machine_11)

**Planned:** Archive/cleanup commands, full documentation suite
