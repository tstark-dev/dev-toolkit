# Dev-Toolkit System Deep-Dive

**Last Updated:** 2026-01-14
**Maintenance:** Update when architecture changes, not every session

---

## Table of Contents

1. [Purpose & Architecture](#1-purpose--architecture)
2. [Component Details](#2-component-details)
3. [Deployment System](#3-deployment-system)
4. [Slash Command Workflows](#4-slash-command-workflows)
5. [Session Management](#5-session-management)
6. [Integration Points](#6-integration-points)
7. [Implementation Status](#7-implementation-status)

---

## 1. Purpose & Architecture

### 1.1 Problem Statement

Claude Code workflows need:
- Consistent project structure across initiatives
- Automated deployment to multi-machine infrastructure
- Planning and implementation workflows that preserve context
- Port allocation without conflicts
- Service discovery and routing automation
- Backwards compatibility as the system evolves

### 1.2 Solution Architecture

Dev-toolkit provides **three layers**:

**Layer 1: Stable CLI Contracts**
- `dev init`, `dev deploy`, `dev archive`, `dev cleanup`
- User-facing interface that never breaks
- Orchestrates all other components

**Layer 2: Infrastructure Automation**
- Python CLIs for deterministic operations (no LLM overhead)
- Port allocation, service registry, Traefik config generation
- State management in JSON files

**Layer 3: Claude Workflows**
- Slash commands (/discovery, /planning, /implement)
- Session management (project.yaml, session.yaml)
- Planning and handoff documents

### 1.3 Design Philosophy

**Stable interfaces, flexible implementation:**
- Projects depend on CLI signatures and schemas (Layer 1)
- Internal implementation can change freely (Layer 2)
- Workflows can evolve without breaking projects (Layer 3)

**No frameworks, minimal dependencies:**
- Bash for orchestration
- Python 3 + standard library for logic
- PyYAML only external dependency
- No MCP overhead for deterministic operations

**Self-documenting code:**
- Clear variable names
- Comments explain "why", not "what"
- Help text in all CLI tools
- Documentation for contracts only

---

## 2. Component Details

### 2.1 CLI Tool: `bin/dev`

**Language:** Bash
**Purpose:** Main orchestrator for project lifecycle
**Dependencies:** yq, git, gh (optional), docker-compose

#### Commands Implemented

**`dev init <name> [--no-remote]`**

Creates new project from seed template.

```bash
dev init my-service
dev init my-service --no-remote  # Skip GitHub repo creation
```

**Process:**
1. Detect GitHub org from current directory path:
   - `*/projects/software/personal/code*` → `tstark-personal`
   - `*/projects/software/platform/code*` → `tstark-platform`
2. Copy `templates/seed/` to `<name>/`
3. Substitute placeholders:
   - `{{PROJECT_NAME}}` → project name
   - `{{PACKAGE_NAME}}` → snake_case version
   - `{{CREATED_DATE}}` → YYYY-MM-DD
   - `{{TOOLKIT_PATH}}` → absolute path to dev-toolkit
4. Initialize git repo (main branch)
5. Create Python venv if python3.13 available
6. Create GitHub repo and push (if org detected and `--no-remote` not set)
7. Optionally launch `claude-start`

**Generated project.yaml:**
```yaml
type: pending
name: <project-name>
service_name: <package_name>
created: YYYY-MM-DD

deployment:
  protocol: null
  traefik_hostname: null
  dev:
    machine: null
    port: null
  prod:
    machine: null
    port: null
```

---

**`dev deploy <env>`** (dev|prod)

Deploys project to specified environment.

```bash
dev deploy dev   # Deploy to development (machine_12)
dev deploy prod  # Deploy to production (machine_11)
```

**Process:**
1. Read `.project/project.yaml` for deployment config
2. Validate environment is configured (machine, protocol, hostname)
3. Check if port already allocated:
   - If null: allocate port via `port-allocator`
   - If assigned: reuse existing port
4. Update `project.yaml` with allocated port (first deploy only)
5. Register service via `service-registry add`
6. Configure Traefik via `traefik-config upsert`
7. Deploy container:
   ```bash
   PORT=<allocated-port> docker-compose -f docker-compose.<env>.yml up -d --build
   ```
8. Update service status to "running"
9. Report deployment summary

**Environment variable:**
- `DEV_TOOLKIT_DIR` - Toolkit location (defaults to `~/dev-toolkit`)

---

#### Commands Planned (Not Implemented)

**`dev archive [path]`**
- Archive project for maintenance
- Move to archive location
- Update service registry status to "archived"
- Preserve deployment config for potential restoration

**`dev cleanup <name>`**
- Remove all project artifacts
- Release allocated ports
- Remove from service registry
- Remove Traefik configuration
- Stop and remove containers
- Optionally delete project directory

---

### 2.2 CLI Tool: `bin/port-allocator`

**Language:** Python 3
**Purpose:** Allocate unused ports from machine-specific ranges
**Dependencies:** Standard library only (json, pathlib, argparse)

#### Port Ranges

```python
MACHINE_RANGES = {
    "machine_11": (8000, 8999),  # Production
    "machine_12": (9000, 9899),  # Development
    "local": (9900, 9999),       # Unmanaged testing
}
```

#### Usage

```bash
# Allocate port
port-allocator --machine machine_12 --service my-service-dev
# Output: 9001

# List allocations
port-allocator --list
# Output:
# machine_12:
#   9000: test-dev

# Release port
port-allocator --release --machine machine_12 --port 9001
```

#### Registry Format

**File:** `~/.dev-toolkit/ports.json`

```json
{
  "machine_12": {
    "9000": "test-dev",
    "9001": "my-service-dev"
  },
  "machine_11": {
    "8000": "api-prod",
    "8001": "web-prod"
  }
}
```

#### Algorithm

```python
def allocate_port(machine: str, service: str) -> int:
    # 1. Check if service already has port (idempotent)
    existing = find_existing_port(machine, service)
    if existing:
        return existing

    # 2. Find first unused port in range
    start, end = MACHINE_RANGES[machine]
    for port in range(start, end + 1):
        if port not in allocated_ports[machine]:
            # 3. Allocate and save
            allocated_ports[machine][port] = service
            save_registry()
            return port

    # 4. Range exhausted
    raise Exception(f"No ports available on {machine}")
```

#### Error Handling

- Missing registry file: Creates new empty registry
- Invalid machine: Exits with error message
- Port range exhausted: Exits with error message
- Concurrent access: Atomic file writes (write to temp, rename)

---

### 2.3 CLI Tool: `bin/service-registry`

**Language:** Python 3
**Purpose:** Track deployed services globally across machines/environments
**Dependencies:** Standard library only (json, datetime, pathlib, argparse)

#### Usage

```bash
# Add/update service
service-registry add \
  --name my-service \
  --env dev \
  --machine machine_12 \
  --port 9001 \
  --compose /path/to/docker-compose.dev.yml

# Get service info
service-registry get my-service
# Output: JSON with all environments

# List services
service-registry list                      # All services
service-registry list --machine machine_12 # Filter by machine
service-registry list --env dev           # Filter by environment

# Remove environment
service-registry remove --name my-service --env dev

# Update status
service-registry update --name my-service --env dev --status stopped
```

#### Registry Format

**File:** `~/dev-toolkit/registry/services.json`

```json
{
  "my-service": {
    "name": "my-service",
    "type": "web-service",
    "environments": {
      "dev": {
        "machine": "machine_12",
        "port": 9001,
        "status": "running",
        "deployed_at": "2026-01-14T08:31:08.597472Z",
        "compose_file": "/path/to/docker-compose.dev.yml"
      },
      "prod": {
        "machine": "machine_11",
        "port": 8001,
        "status": "running",
        "deployed_at": "2026-01-14T10:15:22.123456Z",
        "compose_file": "/path/to/docker-compose.prod.yml"
      }
    }
  }
}
```

#### Service Lifecycle

```
1. add      → status: "running", deployed_at: now
2. update   → status: "stopped" | "running" | "error"
3. remove   → Delete environment entry
4. If all environments removed → Delete service entry
```

#### Query Operations

**Get service:**
- Returns full service object with all environments
- Used by `dev deploy` to check existing deployments

**List services:**
- Returns array of service objects
- Supports filtering by machine, environment, status
- Used for deployment audits and monitoring

---

### 2.4 CLI Tool: `bin/traefik-config`

**Language:** Python 3
**Purpose:** Generate and manage Traefik routing configuration
**Dependencies:** PyYAML

#### Usage

```bash
# Create/update routing config
traefik-config upsert \
  --project my-service \
  --env dev \
  --hostname myservice-dev.local.fbnapps.com \
  --port 9001 \
  --machine machine_12 \
  --protocol http \
  --container-name my-service  # Optional, for machine_11 only

# Remove routing config
traefik-config remove --project my-service [--env dev]

# List all configs
traefik-config list
```

#### Output Location

**Directory:** `/mnt/machine11/mycloud/apps/traefik/rules/`
**Filename:** `<project-name>.yml`

**Note:** Requires SMB mount to machine_11 at `/mnt/machine11/`

#### Generated Config Format

**HTTP Service (machine_12):**

```yaml
# my-service.yml
# Managed by dev-toolkit
# Generated: 2026-01-14 12:34:56

http:
  routers:
    my-service-dev:
      entryPoints:
        - https
      rule: "Host(`myservice-dev.local.fbnapps.com`)"
      service: my-service-dev-svc
      tls:
        certResolver: cloudflare

  services:
    my-service-dev-svc:
      loadBalancer:
        servers:
          - url: "http://192.168.1.12:9001"
```

**gRPC Service (machine_12):**

```yaml
http:
  routers:
    my-service-dev:
      entryPoints:
        - https
      rule: "Host(`myservice-dev.local.fbnapps.com`)"
      service: my-service-dev-svc
      tls:
        certResolver: cloudflare

  services:
    my-service-dev-svc:
      loadBalancer:
        servers:
          - url: "h2c://192.168.1.12:9001"
        serversTransport: grpc-transport
```

**Service on machine_11 with container name:**

```yaml
http:
  services:
    my-service-prod-svc:
      loadBalancer:
        servers:
          - url: "http://my-service:9000"  # Internal Docker network
```

#### Routing Logic

```python
def generate_service_url(machine: str, port: int, protocol: str, container: str = None) -> str:
    if machine == "machine_11" and container:
        # Use Docker internal networking
        return f"{protocol}://{container}:9000"
    elif machine == "machine_11":
        # Use host networking
        return f"{protocol}://192.168.1.11:{port}"
    elif machine == "machine_12":
        # Always use host networking
        return f"{protocol}://192.168.1.12:{port}"
```

#### Protocol Support

- **http:** Standard HTTP service, uses `http://` URLs
- **grpc:** gRPC service, uses `h2c://` URLs and adds `serversTransport: grpc-transport`

#### Multi-Environment Handling

Single project file contains all environments:

```yaml
http:
  routers:
    my-service-dev: { ... }
    my-service-prod: { ... }

  services:
    my-service-dev-svc: { ... }
    my-service-prod-svc: { ... }
```

Removing specific environment removes only that router/service pair.
Removing all environments deletes the entire file.

---

### 2.5 CLI Tool: `bin/claude-start`

**Language:** Bash
**Purpose:** Smart launcher that detects venv and custom prompts

#### Features

**1. Python venv detection:**
```bash
# Searches for (in order):
# - .venv/
# - venv/
# - env/

if [ -f ".venv/bin/activate" ]; then
    source .venv/bin/activate
fi
```

**2. Custom system prompt:**
```bash
if [ -f ".claude/system-prompt.txt" ]; then
    claude --system-prompt "$(cat .claude/system-prompt.txt)"
else
    claude
fi
```

**3. Initiative detection:**
```bash
# Detects if directory is an "initiative" (has plan.md, status.yaml, session.yaml)
# Auto-prompts Claude to read context files

if is_initiative; then
    claude --prompt "Read plan.md, status.yaml, and session.yaml to understand current state"
fi
```

**4. Startup command:**
```bash
if [ -f ".claude/commands/startup.md" ]; then
    # Loads startup message/command
    # Used by seed template to display "Discovery Toolkit v0.0.1"
fi
```

#### Usage

```bash
# From any project directory
claude-start

# Or via dev init (optional)
dev init my-project
# Prompt: "Start Claude Code session? (y/n)"
```

---

## 3. Deployment System

### 3.1 First Deployment Flow

```
User: dev deploy dev
  │
  ├─→ Read .project/project.yaml
  │   └─→ deployment.dev.port = null
  │
  ├─→ Allocate port
  │   └─→ port-allocator --machine machine_12 --service my-service-dev
  │       └─→ Returns: 9001
  │
  ├─→ Update project.yaml
  │   └─→ deployment.dev.port = 9001
  │
  ├─→ Register service
  │   └─→ service-registry add --name my-service --env dev --machine machine_12 --port 9001
  │
  ├─→ Configure Traefik
  │   └─→ traefik-config upsert --project my-service --env dev \
  │         --hostname myservice-dev.local.fbnapps.com --port 9001 \
  │         --machine machine_12 --protocol http
  │
  ├─→ Deploy container
  │   └─→ PORT=9001 docker-compose -f docker-compose.dev.yml up -d --build
  │
  └─→ Report success
      └─→ "Deployed my-service-dev to machine_12:9001"
```

### 3.2 Redeployment Flow

```
User: dev deploy dev
  │
  ├─→ Read .project/project.yaml
  │   └─→ deployment.dev.port = 9001 (already allocated)
  │
  ├─→ Update service registry
  │   └─→ service-registry update --name my-service --env dev --status running
  │
  ├─→ Deploy container
  │   └─→ PORT=9001 docker-compose -f docker-compose.dev.yml up -d --build
  │
  └─→ Report success
      └─→ "Redeployed my-service-dev to machine_12:9001"
```

### 3.3 Docker Compose Requirements

**Environment-specific files:**
- `docker-compose.dev.yml` - Development environment
- `docker-compose.prod.yml` - Production environment

**Port mapping convention:**
```yaml
services:
  app:
    ports:
      - "${PORT:-9900}:9000"
    user: "1000:1000"
```

**Why this format:**
- Internal port: Always 9000 (consistent across environments)
- External port: `${PORT:-9900}`
  - During deployment: Set by `dev deploy` (e.g., PORT=9001)
  - Local testing: Defaults to 9900 (unmanaged range)
- User: 1000:1000 (non-root, standard UID/GID)

### 3.4 State Consistency

**Three sources of truth:**

1. **project.yaml** - Project's view of its deployment
2. **ports.json** - Global port allocation registry
3. **services.json** - Global service deployment registry

**Consistency guarantees:**

```
If project.yaml has port X:
  → ports.json must have machine:X → service
  → services.json must have service.env.port = X

If ports.json has machine:X → service:
  → Project's project.yaml must have deployment.env.port = X

If services.json has service.env.port = X:
  → Project's project.yaml must have deployment.env.port = X
  → ports.json must have machine:X → service
```

**Recovery from inconsistency:**
- `dev deploy` is idempotent - re-running fixes inconsistencies
- If port allocated but service not registered: registers service
- If service registered but Traefik config missing: regenerates config

---

## 4. Slash Command Workflows

### 4.1 /discovery - Project Exploration

**Spec:** `standards/commands/discovery.md`
**Purpose:** Freeform conversation to understand what you're building

#### Flow

```
1. Listen to user's story
   └─→ Open-ended questions
   └─→ Understand goals, not just requirements

2. Explore the idea
   └─→ What problem are you solving?
   └─→ Who is the user?
   └─→ What scale/complexity?
   └─→ Any constraints (tech, time, resources)?

3. Identify project type
   └─→ web-service (HTTP API, REST, GraphQL)
   └─→ grpc-service (gRPC API)
   └─→ worker (background processor, cron jobs)
   └─→ library (package, SDK)
   └─→ tool (CLI, utility)
   └─→ other (specify)

4. Determine tech stack
   └─→ Language (default: Python)
   └─→ Frameworks
   └─→ Database
   └─→ Dependencies

5. Clarify deployment
   └─→ Dev environment: machine_12 (always)
   └─→ Prod environment: machine_11 | machine_12 | null (ask if needed)
   └─→ Protocol: http | grpc
   └─→ Hostname: <project>-dev.local.fbnapps.com (dev), <project>.local.fbnapps.com (prod)
   └─→ Ports: Allocated automatically (don't ask)

6. Present summary
   └─→ "Here's what I understand..."
   └─→ Get user approval

7. Write discovery.md
   └─→ .project/discovery.md
   └─→ Full conversation summary
   └─→ Decisions and rationale

8. Update project.yaml
   └─→ type: <determined-type>
   └─→ deployment.protocol: http | grpc
   └─→ deployment.traefik_hostname: <hostname>
   └─→ deployment.dev.machine: machine_12
   └─→ deployment.prod.machine: <machine> | null
```

#### Defaults Assumed (Don't Ask)

- **Language:** Python (unless user specifies otherwise)
- **Deployment:** Docker container
- **Ports:** Dynamically allocated by `dev deploy`
- **Dev machine:** machine_12 (always)
- **Traefik hostname:** `<project>-dev.local.fbnapps.com` (dev), `<project>.local.fbnapps.com` (prod)

#### When to Ask

- **Prod machine:** Only if production deployment is needed (machine_11 vs machine_12)
- **Protocol:** Only if non-HTTP service (gRPC, WebSocket, etc.)
- **Tech stack:** If non-Python or specific framework required
- **Database:** If persistence needed

#### Discovery Document Format

```markdown
# Discovery: <Project Name>

**Date:** YYYY-MM-DD
**Status:** completed

## Problem Statement

What problem are we solving?

## User Story

Who is the user and what do they need?

## Project Type

web-service | grpc-service | worker | library | tool | other

## Tech Stack

- Language: Python 3.13
- Framework: FastAPI
- Database: PostgreSQL
- Other: Redis for caching

## Deployment Strategy

- Dev: machine_12, http, myproject-dev.local.fbnapps.com
- Prod: machine_11, http, myproject.local.fbnapps.com

## Scope & Scale

- Expected traffic: 100 req/min
- Data volume: ~1GB
- Complexity: Medium

## Constraints

- Must complete in 2 weeks
- Limited to existing infrastructure
- Must integrate with existing auth system

## Decisions Made

1. **Decision:** Use FastAPI instead of Flask
   **Rationale:** Need async support for high throughput

2. **Decision:** Deploy to machine_11 for production
   **Rationale:** Requires 24/7 uptime, machine_11 is prod host

## Next Steps

1. Run /planning to create implementation plan
2. Implement core API endpoints
3. Deploy to dev environment for testing
```

---

### 4.2 /planning - Implementation Planning

**Spec:** `standards/commands/planning.md`
**Purpose:** Create detailed implementation plans

#### Flow

```
1. Understand the task
   └─→ Read .project/discovery.md (if seed project)
   └─→ Read existing codebase (if existing project)
   └─→ Understand current state

2. Explore codebase
   └─→ Glob for relevant files
   └─→ Grep for patterns
   └─→ Read key files
   └─→ Understand architecture

3. Design approach
   └─→ Break down into steps
   └─→ Identify files to change
   └─→ Consider risks
   └─→ Plan testing

4. Create plan file
   └─→ .project/plans/YYYY-MM-DD-<slug>.md
   └─→ Follow template format

5. Present to user
   └─→ Explain approach
   └─→ Highlight key decisions
   └─→ Get approval

6. Update session.yaml
   └─→ mode: planning
   └─→ focus.plan_ref: <plan-file>
```

#### Plan Document Format

```markdown
# <Title>

**Created:** YYYY-MM-DD
**Status:** draft | approved | completed

## Goal

Clear, concise statement of what we're building.

## Context

- Current state of codebase
- Related systems/components
- Previous decisions that affect this work

## Implementation Steps

1. **Step 1: <Description>**
   - Sub-task A
   - Sub-task B

2. **Step 2: <Description>**
   - Sub-task A
   - Sub-task B

3. **Step 3: <Description>**
   - Sub-task A
   - Sub-task B

## Files to Change

- `path/to/file1.py` - Add new function X
- `path/to/file2.py` - Refactor class Y
- `path/to/file3.py` - New file for Z

## Risks/Considerations

- **Risk 1:** Description and mitigation
- **Risk 2:** Description and mitigation

## Testing Plan

- Unit tests: Test X, Y, Z
- Integration tests: Test A, B, C
- Manual testing: Verify D, E, F

## Docker Configuration

(If creating new service)

### docker-compose.dev.yml

```yaml
services:
  app:
    build: .
    ports:
      - "${PORT:-9900}:9000"
    user: "1000:1000"
    environment:
      - ENV=dev
```

### docker-compose.prod.yml

```yaml
services:
  app:
    build: .
    ports:
      - "${PORT:-9900}:9000"
    user: "1000:1000"
    environment:
      - ENV=prod
```
```

#### Docker Requirements (Always Apply)

- Create environment-specific compose files
- Internal port: Always 9000
- External port: `${PORT:-9900}` (overridden during deployment)
- User: `1000:1000` (non-root)
- Format: `ports: - "${PORT:-9900}:9000"`

---

### 4.3 /implement - Execute Plan

**Spec:** `standards/commands/implement.md`
**Purpose:** Execute approved implementation plans

#### Flow

```
1. Load plan
   └─→ Read .project/plans/<plan-file>
   └─→ Verify status is "approved"

2. Create task list
   └─→ TodoWrite with all steps from plan
   └─→ One task per implementation step

3. Execute systematically
   └─→ ONE task in_progress at a time
   └─→ Read files before editing
   └─→ Make changes
   └─→ Mark completed IMMEDIATELY
   └─→ Move to next task

4. Test and verify
   └─→ Run tests (if specified in plan)
   └─→ Manual verification (if needed)

5. Update plan status
   └─→ status: completed
   └─→ Add completion notes

6. Update session.yaml
   └─→ mode: implementation
   └─→ focus.task: <current-task>
   └─→ Add decision records
```

#### Rules

**Follow the plan:**
- Don't deviate without user approval
- If plan is unclear, ask for clarification
- If plan is wrong, propose changes and get approval

**Read before editing:**
- Never edit files you haven't read
- Understand existing code before changing
- Preserve existing patterns

**Task discipline:**
- Exactly ONE task `in_progress` at a time
- Mark `completed` IMMEDIATELY after finishing
- Never batch completions

**When blocked:**
- State clearly: "I'm blocked. [reason]."
- Stop working
- Wait for blocker resolution or explicit instruction

---

## 5. Session Management

### 5.1 Project Metadata: project.yaml

**Location:** `.project/project.yaml`
**Purpose:** Project metadata and deployment configuration

#### Schema

```yaml
type: pending | web-service | grpc-service | worker | library | tool | other
name: <project-name>
service_name: <package_name>
created: YYYY-MM-DD

deployment:
  protocol: null | http | grpc
  traefik_hostname: null | <hostname>
  dev:
    machine: null | machine_12
    port: null | <port>
  prod:
    machine: null | machine_11 | machine_12
    port: null | <port>
```

#### Lifecycle

```
1. Created by dev init
   └─→ type: pending, all deployment fields: null

2. Updated by /discovery
   └─→ type: <determined-type>
   └─→ deployment.protocol: http | grpc
   └─→ deployment.traefik_hostname: <hostname>
   └─→ deployment.dev.machine: machine_12
   └─→ deployment.prod.machine: <machine> | null

3. Updated by dev deploy (first time)
   └─→ deployment.dev.port: <allocated-port>

4. Updated by dev deploy prod (if prod configured)
   └─→ deployment.prod.port: <allocated-port>
```

---

### 5.2 Session State: session.yaml

**Location:** `.project/session.yaml`
**Purpose:** Track current session state, decisions, and context

#### Schema

```yaml
started: "YYYY-MM-DDTHH:MM:SS-TZ"
last_updated: "YYYY-MM-DDTHH:MM:SS-TZ"
update_source: "auto" | "active_session"
mode: idle | discovery | planning | implementation

focus:
  task: "<current task description>"
  plan_ref: "<path to plan file>"
  files: []

decisions:
  - q: "<question>"
    a: "<answer>"
    why: "<reasoning>"
    timestamp: "YYYY-MM-DDTHH:MM:SS-TZ"

blockers: []

next:
  - "<next step>"

notes: |
  Freeform notes
```

#### Mode States

- **idle:** No active work, waiting for user input
- **discovery:** Running /discovery command
- **planning:** Creating implementation plan
- **implementation:** Executing approved plan

#### Update Protocol

**active_session:**
- Current Claude session makes changes
- Updates `last_updated` timestamp
- Sets `update_source: "active_session"`

**auto:**
- System updates (e.g., plan completion)
- Updates `last_updated` timestamp
- Sets `update_source: "auto"`

#### Decision Records

**Purpose:** Preserve context for future sessions

```yaml
decisions:
  - q: "Should we use FastAPI or Flask?"
    a: "FastAPI"
    why: "Need async support for high throughput"
    timestamp: "2026-01-14T10:30:00-05:00"

  - q: "Deploy prod to machine_11 or machine_12?"
    a: "machine_11"
    why: "Requires 24/7 uptime, machine_11 is prod host"
    timestamp: "2026-01-14T10:32:00-05:00"
```

---

### 5.3 Session Handoffs

**Location:** `.project/sessions/`
**Purpose:** Detailed handoff documents between sessions

#### Filename Format

```
YYYY-MM-DDTHHMM-handoff.md
```

Examples:
- `2026-01-13T2330-handoff.md`
- `2026-01-14T0815-handoff.md`

#### Document Format

```markdown
# Session Handoff - YYYY-MM-DD HH:MM

## Session Summary

What was accomplished in this session.

## Current State

- Mode: <idle|discovery|planning|implementation>
- Focus: <current task>
- Status: <where we are>

## Decisions Made

1. **Decision:** <decision>
   **Rationale:** <why>

2. **Decision:** <decision>
   **Rationale:** <why>

## Blockers

- [ ] Blocker 1 description
- [ ] Blocker 2 description

## Next Steps

1. Step 1
2. Step 2
3. Step 3

## Context for Next Session

Important information for the next session to know.

## Files Changed

- `path/to/file1.py` - Description
- `path/to/file2.py` - Description

## Notes

Any additional context or observations.
```

---

## 6. Integration Points

### 6.1 Docker Integration

**Requirements:**
- Docker and docker-compose installed
- User has permission to run docker commands
- Compose files follow port mapping convention

**Port Convention:**
```yaml
ports:
  - "${PORT:-9900}:9000"
```

**Deployment:**
```bash
PORT=9001 docker-compose -f docker-compose.dev.yml up -d --build
```

**Container naming:**
- If `container_name` specified: Used for Traefik routing on machine_11
- If not specified: Auto-generated by Docker

---

### 6.2 GitHub Integration

**Auto-detection:**
```bash
current_path=$(pwd)

if [[ "$current_path" == */projects/software/personal/code* ]]; then
    org="tstark-personal"
elif [[ "$current_path" == */projects/software/platform/code* ]]; then
    org="tstark-platform"
fi
```

**Repo creation:**
```bash
gh repo create "$org/$project_name" \
  --private \
  --description "..." \
  --confirm
```

**Initial push:**
```bash
git remote add origin "https://github.com/$org/$project_name.git"
git push -u origin main
```

**Opt-out:**
```bash
dev init my-project --no-remote
```

---

### 6.3 Traefik Integration

**Requirements:**
- Traefik running on machine_11
- SMB mount to `/mnt/machine11/mycloud/apps/traefik/rules/`
- Traefik watching rules directory for changes

**Config generation:**
```python
# Write to /mnt/machine11/mycloud/apps/traefik/rules/<project>.yml
config = {
    "http": {
        "routers": { ... },
        "services": { ... }
    }
}

with open(f"/mnt/machine11/mycloud/apps/traefik/rules/{project}.yml", "w") as f:
    yaml.dump(config, f)
```

**Auto-reload:**
- Traefik watches rules directory
- Changes detected within seconds
- No restart required

---

### 6.4 SSH Integration (Planned)

**Requirements:**
- SSH access to machine_11 and machine_12
- SSH keys configured (`~/.ssh/id_rsa`)
- No sudo password required for docker commands

**Planned usage:**
```bash
# Deploy to remote machine
ssh tyler@192.168.1.11 "cd $remote_path && PORT=$port docker-compose -f docker-compose.prod.yml up -d --build"
```

**Current limitation:**
- Remote deployment not implemented
- Only local deployment (machine_12) works
- SSH required for production (machine_11) deployment

---

### 6.5 Machine Configuration

**File:** `config/machines.yaml`

```yaml
machines:
  machine_11:
    host: 192.168.1.11
    user: tyler
    ssh_key: ~/.ssh/id_rsa
    docker_root: /opt/mycloud/docker
    traefik_config: /mnt/machine11/mycloud/apps/traefik/rules
    port_range: [8000, 8999]
    purpose: production
    description: "Main Docker host - production services"

  machine_12:
    host: 192.168.1.12
    user: tyler
    ssh_key: ~/.ssh/id_rsa
    docker_root: /home/tyler/docker
    traefik_config: /mnt/machine11/mycloud/apps/traefik/rules
    port_range: [9000, 9899]
    purpose: development
    description: "GPU workstation - development and GPU workloads"
```

**Usage:**
- Read by Python CLIs for machine-specific config
- Port ranges defined here
- SSH connection details
- File paths for remote operations

---

## 7. Implementation Status

### 7.1 Completed Features

**CLI Tools:**
- ✅ `dev init` - Project creation from seed template
- ✅ `dev deploy` - Local deployment (machine_12)
- ✅ `port-allocator` - Full port allocation system
- ✅ `service-registry` - Full service tracking
- ✅ `traefik-config` - Full routing config generation
- ✅ `claude-start` - Smart launcher with venv/prompt detection

**Templates:**
- ✅ Seed template with .project/ and .claude/ structure
- ✅ Placeholder substitution
- ✅ Git initialization
- ✅ GitHub repo creation

**Standards:**
- ✅ Discovery command spec
- ✅ Planning command spec
- ✅ Implement command spec

**Documentation:**
- ✅ Deployment system architecture
- ✅ Port allocation strategy
- ✅ CLAUDE.md with toolkit instructions
- ✅ README.md with overview

**Session Management:**
- ✅ project.yaml schema and lifecycle
- ✅ session.yaml schema and update protocol
- ✅ Session handoff format

**Real-World Validation:**
- ✅ One service deployed (test-dev on machine_12:9000)
- ✅ Port allocation working (1 port allocated)
- ✅ Service registry working (1 service tracked)
- ✅ Traefik routing working

---

### 7.2 In Progress

**Remote Deployment:**
- 🚧 SSH deployment to machine_11
- 🚧 Remote docker-compose execution
- 🚧 Error handling for remote operations

---

### 7.3 Planned Features

**CLI Commands:**
- ⏳ `dev archive [path]` - Archive projects for maintenance
- ⏳ `dev cleanup <name>` - Remove all project artifacts

**Documentation:**
- ⏳ CLI reference documentation (docs/reference/)
- ⏳ Getting started guide (docs/wiki/)
- ⏳ Schema documentation (standards/schemas/)
- ⏳ Contract specifications (standards/contracts/)

**Templates:**
- ⏳ Additional templates (web-service, grpc-service, worker)
- ⏳ Template customization system

**Tools:**
- ⏳ Migration tools for schema changes
- ⏳ Validation tools for state consistency
- ⏳ Health check tools for deployed services

**Session Management:**
- ⏳ Automatic session archiving
- ⏳ Session search/query tools
- ⏳ Decision history visualization

---

### 7.4 Known Limitations

**Deployment:**
- Cannot deploy to machine_11 remotely (requires SSH implementation)
- No rollback mechanism for failed deployments
- No health checks after deployment
- No container log viewing

**Port Allocation:**
- No automatic port reclamation from stopped services
- No port conflict detection across physical machines
- Manual intervention required if registry becomes inconsistent

**Service Registry:**
- No automatic status updates (must be manual)
- No container health monitoring
- No deployment history tracking

**Traefik Config:**
- No validation of generated configs
- No testing before Traefik reloads
- No backup/restore mechanism for configs

**Session Management:**
- No automatic session archiving
- No search functionality for old sessions
- No visualization of decision history

**General:**
- No test suite for CLI tools
- No CI/CD for toolkit itself
- No versioning system for templates or standards
- No migration path for breaking changes

---

## 8. Quick Reference

### File Locations

```
Project files:
  .project/project.yaml          Project metadata
  .project/session.yaml          Current session state
  .project/discovery.md          Discovery results
  .project/plans/*.md            Implementation plans
  .project/sessions/*.md         Session handoffs

Global state:
  ~/.dev-toolkit/ports.json      Port allocations
  ~/dev-toolkit/registry/services.json    Deployed services
  /mnt/machine11/.../traefik/rules/*.yml  Routing configs

Configuration:
  ~/dev-toolkit/config/machines.yaml      Machine definitions
  ~/dev-toolkit/.claude/settings.json     Toolkit permissions

Documentation:
  ~/dev-toolkit/docs/architecture/        Architecture docs
  ~/dev-toolkit/standards/commands/       Command specs
  ~/dev-toolkit/CLAUDE.md                 Toolkit instructions
```

### Common Commands

```bash
# Create new project
dev init my-project
dev init my-project --no-remote

# Deploy
dev deploy dev
dev deploy prod

# Port management
port-allocator --machine machine_12 --service my-service-dev
port-allocator --list
port-allocator --release --machine machine_12 --port 9001

# Service registry
service-registry add --name my-service --env dev --machine machine_12 --port 9001
service-registry get my-service
service-registry list --machine machine_12
service-registry update --name my-service --env dev --status stopped
service-registry remove --name my-service --env dev

# Traefik config
traefik-config upsert --project my-service --env dev \
  --hostname myservice-dev.local.fbnapps.com \
  --port 9001 --machine machine_12 --protocol http
traefik-config list
traefik-config remove --project my-service --env dev

# Start Claude
claude-start
```

### Port Ranges

```
machine_11:  8000-8999  (production)
machine_12:  9000-9899  (development)
local:       9900-9999  (unmanaged testing)
```

### Docker Port Convention

```yaml
ports:
  - "${PORT:-9900}:9000"
```

Internal: 9000 (always)
External: $PORT (set during deployment) or 9900 (local testing)

---

**End of Deep-Dive**
