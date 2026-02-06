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

## Infrastructure Standards

When planning Docker, Dockerfile, or docker-compose configuration, follow:
`~/dev-toolkit/standards/docker.md`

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

After plan approval, extract implementation steps and create `.project/backlog.md`.

### Backlog Format

```markdown
# Implementation Backlog

## Block 1: [Block Name]

- [ ] Task description
- [ ] Task description
- [ ] Task description

## Block 2: [Block Name]

- [ ] Task description
- [ ] Task description

## Completed Blocks

### Block 1: [Block Name] ✓
**Completed:** YYYY-MM-DD
```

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
