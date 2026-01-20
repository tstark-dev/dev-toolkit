# Fetch Backlog Command

Pull next block of work from backlog into status.md with time tracking.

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
**Started:** YYYY-MM-DDTHH:MM:SS-07:00

## Tasks

- [ ] Task 1 description - **Est: 45m** | Actual: ___ | Started: ___ | Completed: ___
- [ ] Task 2 description - **Est: 1h** | Actual: ___ | Started: ___ | Completed: ___
- [ ] Task 3 description - **Est: 2h** | Actual: ___ | Started: ___ | Completed: ___
```

When block pulled, update backlog.md:
- Remove block from active section
- Add to "Completed Blocks" with "In Progress" marker
- Will be updated when block actually completes

If backlog is empty, inform user all work is complete.
