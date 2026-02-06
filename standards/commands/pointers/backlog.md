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

Pull next block of work from backlog into status.md.

PROCESS:
1. Read `.project/backlog.md`
2. Find first block under "## Block X:" (not under "Completed Blocks")
3. If `.project/status.md` exists and has incomplete tasks, ask user if they want to append or replace
4. Create/update `.project/status.md` with block tasks
5. Move pulled block header from backlog to "Completed Blocks" section (mark as in-progress)
6. Show user: block name, task count

Status.md format:
```markdown
# Current Work Status

**Block:** Block 1: Core Infrastructure
**Tasks:** 0 of 7 complete
**Started:** YYYY-MM-DD

## Tasks

- [ ] Task 1 description
- [ ] Task 2 description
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
