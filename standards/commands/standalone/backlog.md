# Backlog Command

Manage implementation backlog - fetch next task block or check status.

## Usage

```bash
/backlog              # Fetch next block (default)
/backlog status       # Show status
```

## Prompt

Handle backlog operations based on args parameter.

### No args (default: fetch)

Pull next block of work from backlog into status.md with time tracking.

PROCESS:
1. Read `.project/backlog.md`
2. Find first block under "## Block X:" (not under "Completed Blocks")
3. If `.project/status.md` exists and has incomplete tasks, ask user if they want to append or replace
4. Create/update `.project/status.md` with block tasks and estimates
5. Move pulled block header from backlog to "Completed Blocks" section (mark as in-progress)
6. Show user: block name, task count, total estimated time

Status.md format:
```markdown
# Current Work Status

**Block:** Block 1: Core Infrastructure
**Estimated:** 6h 30m total
**Completed:** 0h 0m (0 of 7 tasks)
**Remaining:** 6h 30m estimated
**Velocity (session):** ___ (calculated as tasks complete)
**Started:** YYYY-MM-DDTHH:MM:SS-08:00

## Tasks

- [ ] Task 1 description - **Est: 45m** | Actual: ___ | Started: ___ | Completed: ___
- [ ] Task 2 description - **Est: 1h** | Actual: ___ | Started: ___ | Completed: ___
```

When block pulled, update backlog.md:
- Remove block from active section
- Add to "Completed Blocks" with "In Progress" marker
- Will be updated when block actually completes

If backlog is empty, inform user all work is complete.

### "status"

Read `.project/backlog.md` and provide a concise status summary.

OUTPUT FORMAT:
```
Backlog: [Plan Name]
Total: X tasks
Completed: X tasks (XX%)
Outstanding: X tasks

[If outstanding > 0:]
Next up:
- Task N.N: [description]
- Task N.N: [description]
```

REQUIREMENTS:
- Count ALL tasks across all blocks (both completed and pending)
- Calculate completion percentage
- If there are outstanding tasks, list the next 2-3 tasks
- If backlog is complete, state "All tasks complete"
- If backlog file doesn't exist, state "No active backlog"

Be concise - no explanations, just the status.
