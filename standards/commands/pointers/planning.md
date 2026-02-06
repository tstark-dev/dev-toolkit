# Planning Command

**Purpose:** Create implementation plans for features and tasks.

---

## Before Planning

1. Check for `.project/discovery.md` and read if it exists
2. Read `.project/project.yaml` for deployment config
3. Follow regular planning flow

---

## Command Flow

1. **Understand the task**
   - Read user request carefully
   - Read `.project/discovery.md` if it exists
   - Ask clarifying questions if needed
   - Identify the scope and requirements

2. **Explore the codebase (conditionally)**
   - **If a discovery doc exists:** The discovery doc IS the complete spec. Do NOT explore code outside this project's directory. Do NOT read parent project source files, old implementations, or referenced standards docs. All patterns, contracts, and architectural decisions are already inlined in the discovery doc. Only explore files within the current project directory to understand what already exists here.
   - **If no discovery doc exists:** Explore freely to understand the codebase:
     - Use Glob to find relevant files
     - Use Grep to search for related code
     - Use Read to understand existing patterns
     - Identify files that will need changes

3. **Create the plan**
   - Write to `.project/plans/<date>-<slug>.md`
   - Use clear, numbered steps
   - List files that will be modified/created
   - Note any architectural decisions
   - Identify potential risks or blockers

4. **Present the plan and request approval**
   - Show summary of the plan to the user
   - Tell user the plan location with clickable WSL path:
     - Format: `\\wsl.localhost\Debian` + absolute path (e.g., `\\wsl.localhost\Debian\home\tyler\dev-toolkit\.project\plans\<filename>`)
     - CRITICAL: Use forward slashes in the path portion, backslashes only for `\\wsl.localhost\Debian`
     - Example: `\\wsl.localhost\Debian/home/tyler/dev-toolkit/.project/plans/2026-01-17-feature-name.md`
   - Use AskUserQuestion tool with question: "Approve this plan?"
     - Options: "Yes, proceed" / "No, needs changes"
   - STOP and wait for user response
   - If "No, needs changes": make adjustments based on feedback and ask again
   - If "Yes, proceed": continue to "After Planning" steps below

---

## Plan File Format

```markdown
# <Plan Title>

**Created:** YYYY-MM-DD
**Status:** draft | approved | completed

## Goal

Brief description of what this plan accomplishes.

## Context

Relevant background information, existing patterns, or constraints.

## Implementation Steps

1. Step 1 description
   - Substep if needed
   - File: `path/to/file.py`

2. Step 2 description
   - File: `path/to/other.py`

3. ...

## Files to Change

- `path/to/file1.py` - Description of changes
- `path/to/file2.py` - Description of changes

## Risks/Considerations

- Any potential issues
- Breaking changes
- Performance concerns

## Testing Plan

- How to verify the implementation works
- Test cases to add
```

---

## Plan File Naming

Use this format: `.project/plans/YYYY-MM-DD-<descriptive-slug>.md`

Examples:
- `.project/plans/2026-01-13-add-user-auth.md`
- `.project/plans/2026-01-13-refactor-database-layer.md`
- `.project/plans/2026-01-13-fix-login-bug.md`

---

## Best Practices

1. **Be specific** - Don't say "update the code", say "add error handling in login.py:45"
2. **List files** - Always include file paths for changes
3. **Consider scale** - Break large plans into phases
4. **Think ahead** - Identify dependencies and blockers

---

## Python Project Requirements

**When planning for Python projects, check project complexity to determine dev dependencies:**

**Project analysis:**
- Single file or simple script → No dev tools needed
- Multi-module structure (src/ directory) → Include `ruff`, `mypy`
- Has tests/ directory or testing mentioned → Include `pytest`
- Web service with API → Include `pytest`, `httpx` (for API testing)

**requirements.txt structure:**
```txt
# Runtime dependencies
flask>=3.0
...

# Development tools (add only if needed based on above)
ruff>=0.1.0
mypy>=1.8.0
pytest>=7.4.0
httpx>=0.25.0  # for API testing
```

---

## Dockerfile Requirements

**For Python projects with Docker deployment:**

**CRITICAL:** Install dependencies as root, set PYTHONPATH, then switch to non-root user before copying application code.

```dockerfile
FROM python:3.11-slim
WORKDIR /app

# Add /app to PYTHONPATH for module imports
ENV PYTHONPATH="/app"

# Install dependencies as root (needs write access to system packages)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code with correct ownership
COPY --chown=1000:1000 src/ ./src/

# Switch to non-root user for runtime
USER 1000:1000

EXPOSE 9000
CMD ["gunicorn", "--bind", "0.0.0.0:9000", "src.app:app"]
```

**Why this order:**
- `pip install` needs root to write to system Python packages
- PYTHONPATH must include /app for module imports to work
- `COPY --chown=1000:1000` sets ownership atomically during copy
- Switch to non-root user for CMD runtime

**Note:** Docker-compose files are auto-generated by `bin/dev deploy` based on project.yaml deployment config. Do not create them manually unless custom configuration is needed.

**Testing scope in implementation:**
- ✓ Verify Docker image builds: `docker build -t <name>:<tag> .`
- ✗ Run containers or test endpoints (belongs in deployment testing)

**Rationale:** Implementation validates build artifacts. Runtime behavior testing belongs in deployment workflows.

---

## Docker-Compose Generation Based on Target Machine

**When creating docker-compose files, check `deployment.<env>.machine` in project.yaml:**

### For machine_11 (Production Docker Host)

Containers on machine_11 join the shared "proxy" network with Traefik. No port exposure needed.

```yaml
services:
  <service>-prod:
    build: .
    container_name: <service>-prod
    user: "1000:1000"
    networks:
      - proxy
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 10s

networks:
  proxy:
    external: true
```

**Key characteristics:**
- NO `ports:` section (Traefik routes directly to container:9000)
- Uses `proxy` network (shared with Traefik on machine_11)
- Uses `build: .` (will be replaced with `image:` during deploy)

### For machine_12 (GPU Workstation / Dev)

Containers on machine_12 expose ports to the host. Traefik routes via IP:PORT. Network name matches environment.

**Dev environment:**
```yaml
services:
  <service>-dev:
    build: .
    container_name: <service>-dev
    user: "1000:1000"
    ports:
      - "${PORT:-9900}:9000"
    networks:
      - dev
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 10s

networks:
  dev:
    external: true
```

**Prod environment:**
```yaml
services:
  <service>-prod:
    build: .
    container_name: <service>-prod
    user: "1000:1000"
    ports:
      - "${PORT:-9900}:9000"
    networks:
      - prod
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 10s

networks:
  prod:
    external: true
```

**Key characteristics:**
- Includes `ports:` section with PORT env var
- PORT allocated from 9000-9899 (dev) or 8000-8999 (prod)
- Traefik routes to `192.168.1.12:<PORT>`
- Network name matches environment (`dev` or `prod`) - NOT shared with machine_11

### Deployment Process

**During `dev deploy <env>`:**
1. Checks `deployment.<env>.machine` from project.yaml
2. Auto-generates docker-compose file from appropriate template if missing
3. For machine_11: Replaces `build: .` with `image: <service>-<env>` after building
4. For machine_12: Passes PORT env var during docker-compose up

---

## After Planning

Once the plan is approved:
1. Update plan status to `approved`
2. **Archive discovery.md** (if it exists):
   - Get plan filename (e.g., `2026-01-15-remote-deployment.md`)
   - Create `.project/discoveries/` directory if it doesn't exist
   - Rename `.project/discovery.md` to `.project/discoveries/YYYY-MM-DD-<plan-name>-discovery.md`
   - This pairs the discovery with the plan using the same base filename
3. Create `.project/backlog.md` with implementation tasks organized into blocks
4. Tell user to run `/backlog` to load first block, then `/implement` to start work

**Note:** When implementation is complete, `/implement` should update the plan status to `completed`.

---

## Backlog Creation

After plan approval, extract implementation steps and create `.project/backlog.md` with time estimates and velocity tracking.

### Backlog Format

```markdown
# Implementation Backlog

## Block 1: [Block Name]
**Estimated:** Xh Ym total
**Actual:** ___ (updated when complete)
**Velocity:** ___ (calculated when complete)

- [ ] Task description - **Est: Xh/Xm** | Actual: ___ | Started: ___ | Completed: ___
- [ ] Task description - **Est: Xh/Xm** | Actual: ___ | Started: ___ | Completed: ___
- [ ] Task description - **Est: Xh/Xm** | Actual: ___ | Started: ___ | Completed: ___

## Block 2: [Block Name]
**Estimated:** Xh Ym total
**Actual:** ___ (updated when complete)
**Velocity:** ___ (calculated when complete)

- [ ] Task description - **Est: Xh/Xm** | Actual: ___ | Started: ___ | Completed: ___
- [ ] Task description - **Est: Xh/Xm** | Actual: ___ | Started: ___ | Completed: ___

## Completed Blocks

### Block 1: [Block Name] ✓
**Estimated:** Xh | **Actual:** Yh | **Velocity:** Z.ZZ
**Pulled:** YYYY-MM-DD | **Completed:** YYYY-MM-DD
```

### Time Estimation Guidelines

**For each task, estimate:**
- Use decimal hours: 2h, 0.75h, 1.5h (or minutes for quick tasks: 15m, 30m, 45m)
- Be realistic, not optimistic
- Include time for: reading code, testing, debugging, documentation
- Round to reasonable increments (0.25h, 0.5h, 1h, 2h, etc.)

**Task complexity guides:**
- **Simple file creation** (boilerplate): 15-30m
- **Configuration file**: 20-45m
- **Simple function/class**: 0.5-1h
- **API endpoint with logic**: 1-2h
- **Complex integration**: 2-4h
- **Database migration**: 0.5-1h
- **Full component/module**: 3-6h
- **Testing suite**: 1-3h

**Block total:**
- Sum all task estimates in block
- Should aim for 4-8 hours per block (half to full day)
- Adjust block size if total is too large/small

### Velocity Tracking

**Velocity = Estimated Time / Actual Time**

- **1.0** = Perfect estimate
- **> 1.0** = Faster than expected (e.g., 1.5 = 50% faster)
- **< 1.0** = Slower than expected (e.g., 0.8 = 20% slower)

**Velocity is calculated:**
1. At task level: task estimate / task actual time
2. At block level: block total estimate / block total actual time
3. Rolling average across all completed blocks

**Use velocity to:**
- Adjust future estimates (if avg velocity = 0.75, a 8h block will likely take ~10.5h)
- Identify problem areas (tasks consistently slower = need breakdown or help)
- Improve estimation accuracy over time

### Block Organization Guidelines

- **5-10 tasks per block** - Manageable scope
- **Group related tasks** - Same component, same phase, similar work
- **Order by dependencies** - What must happen first
- **Each task actionable** - Clear what to do, where to do it
- **Blocks should flow** - Block 1 outputs feed Block 2 inputs

**Example good blocks:**
- "Block 1: Project Setup" (infrastructure files)
- "Block 2: Database Models" (all SQLAlchemy models)
- "Block 3: HTTP API" (all FastAPI routes)

**Bad blocks:**
- "Block 1: Miscellaneous" (no cohesion)
- "Block 2: Everything else" (too vague)
