# Claude Onboarding - Dev-Toolkit Complete Reference

**Purpose:** Complete context for Claude sessions to understand dev-toolkit architecture, seed project structure, and workflows.

**Read this when:** Starting a new session to work on dev-toolkit itself OR starting work in a fresh project created by dev-toolkit.

---

## Part 1: What Dev-Toolkit Is

### Core Function
Dev-toolkit is a **project lifecycle automation system** for Claude Code workflows. It:
1. Creates projects from templates (`dev init`)
2. Manages multi-machine Docker deployments (`dev deploy`)
3. Provides standardized slash commands for project workflows
4. Allocates ports, registers services, configures reverse proxy

### Key Design Philosophy
**Stable interfaces, internal flexibility.** Projects depend on:
- CLI command signatures (e.g., `dev deploy <env>`)
- File schemas (project.yaml, session.yaml)
- Slash command contracts (standards/commands/*.md)

Implementation details can change freely. Projects never break.

### Architecture Overview
```
dev-toolkit/
├── bin/dev                      # Main orchestrator CLI
├── bin/port-allocator           # Port allocation (8000-8999 prod, 9000-9899 dev)
├── bin/service-registry         # Track deployed services globally
├── bin/traefik-config           # Generate Traefik routing configs
├── standards/commands/          # Slash command specifications
├── templates/seed/              # Project template
└── registry/services.json       # Global deployment state

State files (user machine):
~/.dev-toolkit/ports.json        # Port allocations across all projects
```

### Workflow Summary
```
1. dev init my-project           → Creates from seed template
2. /startup                      → Loads context, resumes work
3. /discovery                    → Explore idea, determine tech stack
4. /planning                     → Create implementation plan
5. /implement                    → Execute plan
6. dev deploy dev                → Deploy to development (machine_12)
7. dev deploy prod               → Deploy to production (machine_11)
```

---

## Part 2: Seed Project Structure (Complete Breakdown)

When `dev init my-project` runs, it creates this structure:

```
my-project/
├── .project/                    # Project working state (not application code)
│   ├── project.yaml             # Deployment config + metadata
│   ├── session.yaml             # Current session state (NOT CREATED YET - created by /startup)
│   ├── sessions/                # Conversation archives
│   │   └── .gitkeep
│   ├── plans/                   # Implementation plans (created by /planning)
│   ├── discoveries/             # Discovery outputs (created by /discovery)
│   └── reviews/                 # Code review outputs (created by /code-review)
│
├── .claude/                     # Claude Code configuration
│   ├── settings.json            # Permissions for this project
│   ├── commands/                # Slash command pointers (created by bin/dev during init)
│   │   ├── startup.md           # Points to ~/dev-toolkit/standards/commands/startup.md
│   │   ├── discovery.md         # Points to ~/dev-toolkit/standards/commands/discovery.md
│   │   ├── planning.md          # Points to ~/dev-toolkit/standards/commands/planning.md
│   │   ├── backlog.md           # Points to ~/dev-toolkit/standards/commands/backlog.md
│   │   ├── implement.md         # Points to ~/dev-toolkit/standards/commands/implement.md
│   │   ├── checkpoint.md        # Points to ~/dev-toolkit/standards/commands/checkpoint.md
│   │   └── code-review.md       # Points to ~/dev-toolkit/standards/commands/code-review.md
│   ├── hooks/                   # Custom hooks (empty initially)
│   └── templates/               # Templates copied from toolkit
│       └── review-checklist.md  # Code review template
│
├── CLAUDE.md                    # Project instructions for Claude (from template)
├── README.md                    # Project README (from template)
├── .gitignore                   # Standard gitignore (from template)
│
└── [APPLICATION CODE]           # Created during /implement phase
    └── (depends on project type discovered in /discovery)
```

### File Purposes

#### .project/project.yaml
**Purpose:** Deployment configuration and project metadata
**Created by:** `dev init`
**Updated by:** `/discovery` (adds deployment config), `dev deploy` (adds allocated ports)
**Schema:**
```yaml
type: <project-type>              # Set by /discovery (e.g., 'http-api', 'grpc-service')
name: <project-name>              # From `dev init` argument
service_name: <service-name>      # Sanitized name for docker/traefik
created: <iso-date>               # Timestamp

deployment:
  protocol: http | grpc           # Set by /discovery
  traefik_hostname: <hostname>    # Set by /discovery (e.g., myapi.local.tylerknight.com)
  dev:
    machine: machine_12           # Development always on machine_12
    port: <port>                  # Allocated by bin/port-allocator on first deploy
  prod:
    machine: machine_11 | machine_12  # Set by /discovery
    port: <port>                  # Allocated by bin/port-allocator on first deploy
```

#### .project/session.yaml
**Purpose:** Current session state tracking
**Created by:** `/startup` (first run)
**Updated by:** All slash commands
**Schema:**
```yaml
mode: discovery | planning | implementing | reviewing
focus: <current-task-description>
last_updated: <iso-timestamp>

decisions:
  - decision: <what-was-decided>
    rationale: <why>
    timestamp: <when>

blockers:
  - blocker: <description>
    impact: <how-it-affects-work>
    timestamp: <when>
```

#### .claude/settings.json
**Purpose:** Project-specific permissions
**Contents:**
```json
{
  "permissions": {
    "allow": [
      "Read(./**)",
      "Write(./**)",
      "Edit(./**)",
      "Bash(mkdir:*)",
      "Bash(ls:*)",
      "Bash(docker-compose:*)",
      "Bash(python:*)"
    ]
  }
}
```
Allows Claude to work freely within project directory without prompting.

#### CLAUDE.md
**Purpose:** Project instructions and workflow guide for Claude
**Key sections:**
- Available slash commands
- Workflow sequence
- Session files locations
- Standards location pointer

#### .claude/commands/*.md
**Purpose:** Slash command definitions (pointers to toolkit standards)
**Format:**
```markdown
# Command Name

See: ~/dev-toolkit/standards/commands/command-name.md
```
These are symlink-like pointers. Actual command specs live in toolkit, allowing centralized updates.

---

## Part 3: Slash Commands Deep Dive

### /startup
**Spec:** `standards/commands/startup.md`
**Purpose:** Load context and resume work
**Actions:**
1. Read `.project/sessions/latest-summary.md` (if exists)
2. Read `.project/status.md` (if exists)
3. Read `.project/backlog.md` (if exists)
4. Present current state and next step

**When to use:** First thing in every new Claude session

### /discovery
**Spec:** `standards/commands/discovery.md`
**Purpose:** Freeform conversation to explore project idea
**Actions:**
1. Ask open-ended questions about the project
2. Determine project type, tech stack, deployment needs
3. Create `.project/discovery.md` with findings
4. Update `project.yaml` with deployment config

**Output:** `.project/discoveries/YYYY-MM-DD-<topic>.md`

### /planning
**Spec:** `standards/commands/planning.md`
**Purpose:** Create detailed implementation plan
**Actions:**
1. Read discovery.md
2. Break work into time-boxed blocks
3. Create plan in `.project/plans/YYYY-MM-DD-<feature>.md`
4. Create `.project/backlog.md` with all tasks
5. Get user approval

**Requirements:** Must run after /discovery
**Output:** `.project/plans/YYYY-MM-DD-<feature>.md`, `.project/backlog.md`

### /backlog
**Spec:** `standards/commands/backlog.md`
**Purpose:** Fetch next task block or check status
**Usage:**
- `/backlog` - Fetch next incomplete block from backlog, update status.md
- `/backlog status` - Show completion summary

**Requirements:** Must have backlog.md (created by /planning)

### /implement
**Spec:** `standards/commands/implement.md`
**Purpose:** Execute approved implementation plan
**Actions:**
1. Read plan from `.project/plans/`
2. Read current backlog block from status.md
3. Execute tasks
4. Update backlog.md with completion times
5. Update status.md with progress

**Requirements:** Must have plan and backlog

### /checkpoint
**Spec:** `standards/commands/checkpoint.md`
**Purpose:** Archive conversation and create handoff summary
**Actions:**
1. Create session archive in `.project/sessions/YYYY-MM-DD_HHMMSS.md`
2. Update `.project/sessions/latest-summary.md`
3. Update session.yaml

**When to use:** Before long break, context getting large, natural stopping point

### /code-review
**Spec:** `standards/commands/code-review.md`
**Purpose:** Comprehensive code review against discovery and best practices
**Actions:**
1. Read discovery.md for requirements
2. Review all application code
3. Check against checklist in `.claude/templates/review-checklist.md`
4. Create review in `.project/reviews/YYYY-MM-DD.md`

**Output:** `.project/reviews/YYYY-MM-DD.md`

### /generate-onboarding
**Spec:** `standards/commands/generate-onboarding.md`
**Purpose:** Create comprehensive project context document for Claude sessions
**Actions:**
1. Analyze complete project structure and codebase
2. Extract database schemas from migrations/models
3. Document all API endpoints from route definitions
4. Capture architecture decisions from discovery documents
5. Map directory structure and key files
6. Document environment configuration
7. Create dense, information-rich reference document

**Output:** `.project/CLAUDE_START_HERE.md`

**When to use:**
- After discovery and planning (project structure established)
- After database schema changes
- After significant architectural changes
- Before long gaps in development

---

## Part 4: Deployment System

### Port Allocation
**Tool:** `bin/port-allocator`
**Ranges:**
- Production (machine_11): 8000-8999
- Development (machine_12): 9000-9899

**Algorithm:**
1. Check `~/.dev-toolkit/ports.json`
2. Find first available port in range
3. Allocate to service
4. Write to ports.json and project.yaml

### Service Registry
**Tool:** `bin/service-registry`
**File:** `~/dev-toolkit/registry/services.json`
**Schema:**
```json
{
  "service-name-dev": {
    "project_name": "my-project",
    "service_name": "service-name",
    "environment": "dev",
    "machine": "machine_12",
    "port": 9000,
    "protocol": "http",
    "traefik_hostname": "myapi-dev.local.tylerknight.com",
    "deployed_at": "2026-01-19T12:00:00-07:00"
  }
}
```

**Purpose:** Track all deployed services across all projects and machines

### Traefik Configuration
**Tool:** `bin/traefik-config`
**Output:** `/mnt/machine11/mycloud/apps/traefik/rules/<service-name-env>.yml`
**Supports:** HTTP and gRPC protocols
**Logic:**
- machine_11 deployments: Use container name (e.g., `container:9000`)
- machine_12 deployments: Use IP:PORT (e.g., `192.168.1.12:9000`)

### Deployment Flow
```
1. User runs: dev deploy <env>
2. bin/dev reads project.yaml
3. Allocate port (if first deploy) → port-allocator
4. Build Docker image
5. Deploy container:
   - machine_12: Local docker-compose
   - machine_11: Transfer image via SMB, load via SSH, start via SSH
6. Register service → service-registry
7. Configure Traefik → traefik-config
8. Show deployment URL
```

---

## Part 5: Machine Configuration

### machine_11 (192.168.1.11)
**Role:** Production Docker host
**Access:** SSH (tyler@192.168.1.11), SMB mount (/mnt/machine11/)
**Ports:** 8000-8999
**Docker path:** `/opt/mycloud/docker/`
**Deployment method:** Image transfer via SMB, load/start via SSH

### machine_12 (192.168.1.12)
**Role:** Development/GPU workstation
**Access:** SSH (tyler@192.168.1.12)
**Ports:** 9000-9899
**Deployment method:** Local docker-compose

### Current Machine (WSL2)
**Role:** Development machine where Claude runs
**Mounts:** `/mnt/machine11/` (SMB to machine_11)
**Cannot:** Run Docker commands for machine_11 directly (must SSH)

---

## Part 6: Working on Dev-Toolkit Itself

### Project State Files
When working on dev-toolkit (not a user project):
- `.project/project.yaml` - Toolkit's own metadata
- `.project/session.yaml` - Current session state (if exists)
- `.project/plans/` - Implementation plans for toolkit features
- `.project/sessions/` - Session handoffs
- `.project/status.md` - Current work status
- `.project/backlog.md` - Remaining work queue

### Slash Commands Available
Same as user projects:
- `/startup` - Load context
- `/planning` - Plan new toolkit features
- `/implement` - Build toolkit features
- `/checkpoint` - Archive session

### Key Principle
Dev-toolkit uses its own system. Dogfooding ensures the workflow works.

---

## Part 7: Common Patterns

### Starting Fresh Project
```
1. dev init my-api
2. cd my-api
3. /startup           # Load context (creates session.yaml)
4. /discovery         # Explore idea, set deployment config
5. /planning          # Create plan, backlog
6. /implement         # Execute
7. dev deploy dev     # Deploy to machine_12
```

### Resuming Existing Project
```
1. cd my-project
2. /startup           # Reads latest-summary.md, status.md, backlog.md
                      # Shows: current state, next step
3. Continue work      # Based on status
```

### Typical Session Flow
```
/startup
  ↓
Check status.md for current block
  ↓
/implement (execute current block)
  ↓
/backlog (fetch next block when done)
  ↓
/checkpoint (before ending session)
```

---

## Part 8: Quick Reference

### When Starting Session
1. Always run `/startup` first
2. Check what files exist in `.project/`:
   - `discovery.md` exists? Project idea is defined
   - `plans/` has files? Plan exists
   - `backlog.md` exists? Work is queued
   - `status.md` exists? Work is in progress

### File Creation Timeline
```
dev init              → project.yaml, CLAUDE.md, README.md, .gitignore, .claude/
/startup              → session.yaml
/discovery            → discoveries/<topic>.md, updates project.yaml
/planning             → plans/<feature>.md, backlog.md
/backlog              → status.md (first time)
/implement            → (application code), updates backlog.md, updates status.md
/checkpoint           → sessions/<timestamp>.md, latest-summary.md
/code-review          → reviews/<date>.md
/generate-onboarding  → CLAUDE_START_HERE.md (comprehensive project context)
```

### Critical Contracts (Never Break These)
**CLI signatures:**
- `dev init <name>`
- `dev deploy <env>`
- `dev archive [path]`
- `dev cleanup <name>`

**Schemas:**
- project.yaml structure
- session.yaml structure
- Slash command interfaces (standards/commands/*.md)

**Directory structure:**
- `.project/` location and purpose
- `.claude/` location and purpose
- Seed template structure

---

## Part 9: Reading Priority

**If working on dev-toolkit itself:**
1. This file (CLAUDE_START_HERE.md)
2. .project/status.md (current work)
3. .project/session.yaml (session state)
4. CLAUDE.md (project instructions)
5. docs/architecture/overview.md (architecture details)

**If starting fresh user project:**
1. /startup (loads context automatically)
2. CLAUDE.md (workflow guide)
3. .project/project.yaml (deployment config)

**If resuming user project:**
1. /startup (loads everything needed)

---

## Part 10: Standards Location

All slash command specifications live in:
```
~/dev-toolkit/standards/commands/
├── startup.md
├── discovery.md
├── planning.md
├── backlog.md
├── implement.md
├── checkpoint.md
├── code-review.md
└── generate-onboarding.md
```

User projects point to these via `.claude/commands/*.md` files.

Changing a standard updates behavior for ALL projects (carefully version these).

---

## End of Onboarding

You now have complete context on:
- ✓ Dev-toolkit architecture and purpose
- ✓ Complete seed project structure
- ✓ All slash commands and workflows
- ✓ Deployment system
- ✓ Machine configuration
- ✓ How to work on toolkit itself
- ✓ Common patterns and quick reference

Read `.project/status.md` or run `/startup` to begin work.
