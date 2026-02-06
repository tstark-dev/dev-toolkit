# Implement Command

**Purpose:** Execute tasks from status.md.

---

## Command Flow

1. **Verify git branch**
   - Run `git branch --show-current` to get current branch
   - **If NOT on a feature/* branch:**
     - Stop immediately
     - Inform user: "Code changes only allowed on feature/* branches. Current branch: [branch-name]"
     - Use AskUserQuestion to ask: "What should I do?"
       - Options: "Create new feature branch" / "Switch to existing feature branch" / "Cancel"
     - Wait for user response
   - **If on a feature/* branch:**
     - Verify work fits branch scope by checking branch name against task description
     - If unclear fit, ask user: "Does this work fit the scope of [branch-name]?"
       - Options: "Yes, continue" / "No, need different branch"
     - Continue only after confirmation

2. **Load status**
   - Check if `.project/status.md` exists
   - If missing or empty:
     - **Standard mode:** tell user "No status.md found. Run /backlog first." and stop
     - **Auto mode:** auto-fetch first block from backlog (see Auto Mode section)
   - Read `.project/status.md`
   - If invalid format: tell user "status.md is invalid." and stop
   - Identify current block and tasks with time estimates
   - Find first incomplete task (or resume in-progress task)

3. **Create task list**
   - Use TodoWrite to mirror status.md tasks
   - Mark current task as `in_progress`

4. **Execute tasks**
   - Work through tasks systematically
   - **Before starting task:** Add `Started: YYYY-MM-DDTHH:MM:SS-07:00` timestamp
   - Read files before editing
   - Make changes according to task description
   - **After completing task:** Add `Completed: YYYY-MM-DDTHH:MM:SS-07:00` timestamp
   - **Calculate actual time:** Parse timestamps, compute delta in seconds, format appropriately:
     - < 60 seconds: `Actual: Xs` (e.g., "11s", "45s")
     - 60-3599 seconds: `Actual: Xm` (e.g., "5m", "45m") - round up partial minutes
     - ≥ 3600 seconds: `Actual: Xh Ym` (e.g., "1h 15m", "2h 30m")
   - Update status.md: check box, add timestamps, add actual time
   - Maintain exactly ONE task as `in_progress` at a time

5. **Update progress**
   - After each task completion:
     - Check box in status.md: `- [ ]` → `- [x]`
     - Add actual time spent
     - Update progress count in status.md header
     - Update "Completed" time total in header
     - Update "Remaining" time estimate in header
     - Calculate and update session velocity: `completed_time / estimated_time` for completed tasks
     - **Update backlog.md:** Find matching task in "Completed Blocks" section and update with full timestamps:
       - Format: `- [x] Task description - Est | Started: YYYY-MM-DDTHH:MM:SS-07:00 | Completed: YYYY-MM-DDTHH:MM:SS-07:00 | Actual: Xs/Xm/Xh Ym`
       - Use same time format rules as above (seconds, minutes, or hours+minutes)
     - Keep TodoWrite in sync with status.md

6. **Block completion**
   - When all tasks in status.md are complete
   - Calculate final block metrics:
     - Total actual time
     - Block velocity: `total_estimated / total_actual`
   - Update `.project/backlog.md` completed blocks section:
     - All tasks already have timestamps (updated after each task completion)
     - Add block-level summary: `**Estimated:** Xh Ym (Nmin) | **Actual:** Xh Ym (Nmin) | **Velocity:** N.NNx`
   - **Archive completed plan:**
     - If working from a plan in `.project/plans/`, update plan status to `completed`
     - Move plan file to `.project/plans/archive/`
     - Use Bash `mv` command: `mv .project/plans/plan-name.md .project/plans/archive/`
   - **Standard mode:** Inform user: "Block complete. Velocity: X.XX. Run /backlog for next block"
   - **Auto mode:** Check backlog for remaining blocks:
     - If blocks remain: auto-fetch next block, continue implementation loop
     - If no blocks remain: report overall completion with cumulative metrics

---

## Git Workflow Requirements

**CRITICAL:** All code changes must follow strict git workflow:

### Branch Protection

**Code changes only allowed on feature/* branches:**
- At start of /implement: verify current branch matches `feature/*` pattern
- If not on feature branch: stop and ask user for instructions
- Never make code changes on main, develop, or any other branch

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

### Enforcement

**At /implement start:**
1. Run `git branch --show-current`
2. Verify branch name matches `feature/*`
3. If not: stop, notify user, ask for instruction
4. If yes: verify work scope fits branch name
5. Continue only after confirmation

**During implementation:**
- Never run `git merge` commands
- Only commit and push to current feature branch
- All merges happen via PR on remote

**When shipping:**
- Push feature branch
- Instruct user to create PR (or create via gh CLI if available)
- After remote merge: fetch and fast-forward main locally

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
3. Create `.project/status.md` with block tasks and estimates
4. Move pulled block to "Completed Blocks" section (mark as in-progress)
5. Continue to standard implementation flow

**Block transition** (replaces "Run /backlog for next block" message):
1. Complete current block (update metrics, archive plan if final block)
2. Check backlog for remaining blocks
3. If blocks remain: auto-fetch next block, continue implementation
4. If no blocks remain: report completion with overall metrics

**On blocker:**
- Stop auto mode immediately
- Report the blocker clearly
- User must resolve and restart with `/implement auto` or `/implement` for single block

---

## Task Management

**CRITICAL:** Use TodoWrite throughout implementation AND keep status.md in sync:

1. **At start** - Create todos from status.md tasks
2. **Before work** - Mark task as `in_progress` BEFORE starting
3. **After completion** - Mark task as `completed` in TodoWrite AND check box in status.md
4. **During work** - Add new tasks to both TodoWrite and status.md if needed

**One task at a time:** Only ONE task should be `in_progress` at any moment.

**Dual tracking:** TodoWrite (ephemeral) + status.md (persistent) must stay synchronized.

---

## Implementation Principles

1. **Follow status.md tasks** - Don't deviate without user approval
2. **Read before edit** - Always read files before modifying them
3. **Test as you go** - Don't wait until the end to test
4. **Track progress** - Keep TodoWrite AND status.md updated in real-time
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
