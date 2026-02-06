# Implement Command

**Purpose:** Execute tasks from status.md.

---

## Command Flow

1. **Ensure feature branch**
   - Run `git branch --show-current`
   - **If on `main` or `develop`:** Auto-create a feature branch from the first task in status.md:
     - Slugify the task name → `feature/<slug>`
     - Run `git checkout -b feature/<slug>`
     - Inform user: "Created branch `feature/<slug>`"
   - **If already on a `feature/*` branch:** Continue silently.

2. **Load status**
   - Check if `.project/status.md` exists
   - If missing or empty:
     - **Standard mode:** tell user "No status.md found. Run /backlog first." and stop
     - **Auto mode:** auto-fetch first block from backlog (see Auto Mode section)
   - Read `.project/status.md`
   - If invalid format: tell user "status.md is invalid." and stop
   - Identify current block and tasks
   - Find first incomplete task

3. **Execute tasks**
   - Work through tasks systematically
   - Read files before editing
   - Make changes according to task description
   - After completing each task: check box in status.md `- [ ]` → `- [x]`

4. **Update progress**
   - After each task completion:
     - Check box in status.md
     - Update task count in header (e.g., "3 of 7 complete")

5. **Block completion**
   - When all tasks in status.md are complete:
     - Update `.project/backlog.md`: move block to Completed Blocks with completion date
     - **Archive completed plan:** If this was the final block and working from a plan in `.project/plans/`, update plan status to `completed` and move to `.project/plans/archive/`
     - **Standard mode:** Inform user: "Block complete. Run /backlog for next block"
     - **Auto mode:** Check backlog for remaining blocks:
       - If blocks remain: auto-fetch next block, continue implementation loop
       - If no blocks remain: report overall completion

---

## Git Workflow Requirements

**CRITICAL:** All code changes must follow strict git workflow:

### Branch Protection

**Code changes only allowed on feature/* branches:**
- At start of /implement: verify current branch or auto-create feature branch
- Never make code changes on main, develop, or any other non-feature branch

### Shipping Features

**When feature is ready to ship:**
1. **Push feature branch to remote** - `git push -u origin [feature-branch]`
2. **Never merge locally** - Do NOT run `git merge` commands
3. **Create PR for merge:**
   - MCP server projects: PR from feature/* → main
   - Other projects: PR from feature/* → develop (or main if no develop)
4. **After PR merged remotely:**
   - Fetch changes: `git fetch origin`
   - Switch to main: `git checkout main`
   - Fast-forward: `git pull --ff-only origin main`
   - Delete local feature branch: `git branch -d [feature-branch]`

### Branch Structure by Project Type

**MCP servers:**
- Branches: `feature/*` and `main` only
- PRs: feature/* → main

**Other projects:**
- Branches: `feature/*`, `develop`, `main`
- PRs: feature/* → develop → main

**Detection:** Check `.project/project.yaml` for `type: mcp-server` to determine branch structure.

---

## File Operations

**CRITICAL:** Use proper tools for file operations:
- **Write tool** - Create new files (must Read first if file exists)
- **Edit tool** - Modify existing files (must Read first)
- **Read tool** - Read files before editing

**NEVER use Bash for file operations:**
- ❌ `cat > file` or `cat << EOF` (use Write instead)
- ❌ `echo "text" > file` (use Write instead)
- ❌ `sed -i` or `awk -i` (use Edit instead)

**Bash should ONLY be used for:**
- Running tests, builds, deployments
- Git operations
- Package management (npm, pip, poetry, etc.)
- Process management (docker, systemctl)
- Actual shell commands (ls, mkdir, chmod, etc.)

**Why:** File I/O tools are auto-approvable in Claude Code settings, enabling faster automation. Bash file operations require manual approval.

---

## Usage

```bash
/implement           # Standard mode - work current block
/implement auto      # Auto mode - work all blocks until done
```

### Standard Mode (default)

Reads from `.project/status.md`. If status.md doesn't exist, tell user to run `/backlog` first.

### Auto Mode

Autonomous execution through entire backlog without manual intervention.

**Behavior:**
1. If no `.project/status.md` exists (or is empty): auto-fetch first block from backlog
2. Work the block using standard implementation flow
3. When block completes: auto-update backlog, auto-fetch next block
4. Continue until backlog exhausted or stopped

**Stop conditions:**
- Backlog exhausted (all blocks complete) - success exit
- Error or blocker encountered - stop and report
- User interrupt - stop at current point

**Auto-fetch logic** (replaces "Run /backlog first" message):
1. Read `.project/backlog.md`
2. Find first block under "## Block X:" (not under "Completed Blocks")
3. Create `.project/status.md` with block tasks
4. Move pulled block to "Completed Blocks" section (mark as in-progress)
5. Continue to standard implementation flow

**Block transition** (replaces "Run /backlog for next block" message):
1. Complete current block (update backlog, archive plan if final block)
2. Check backlog for remaining blocks
3. If blocks remain: auto-fetch next block, continue implementation
4. If no blocks remain: report completion

**On blocker:**
- Stop auto mode immediately
- Report the blocker clearly
- User must resolve and restart with `/implement auto` or `/implement` for single block

---

## Implementation Principles

1. **Follow status.md tasks** - Don't deviate without user approval
2. **Read before edit** - Always read files before modifying them
3. **Test as you go** - Don't wait until the end to test
4. **Keep status.md updated** - Check boxes and update task count as you go
5. **Ask when blocked** - Use AskUserQuestion if you hit blockers

---

## Handling Blockers

If you discover issues during implementation:

1. **Stop** - Don't continue implementing
2. **Document** - Explain what you found and why it won't work
3. **Propose** - Suggest adjustments
4. **Get approval** - Wait for user to approve changes
5. **Update status.md** - Modify task description or add new tasks
6. **Resume** - Continue with updated approach

---

## Block Completion

When all tasks in status.md are complete:
- Mark all as checked: `- [x]`
- Update progress count to match total
- **Standard mode:** Inform user: "Block complete. Run /backlog for next block"
- **Auto mode:** Auto-fetch next block or report overall completion
