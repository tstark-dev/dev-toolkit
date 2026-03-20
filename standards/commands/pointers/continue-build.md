# Continue Build Command

**Purpose:** Resume building a feature after an interruption (next day, post-checkpoint, context cleared). Reads the full feature context and picks up where you left off.

---

## Usage

```bash
/continue-build              # Auto-detect in_progress feature
/continue-build <slug>       # Resume specific feature
```

---

## What This Command Does

When the user runs `/continue-build`, execute these steps in order.

### 1. Find the Feature

**If a slug is provided** (`/continue-build <slug>`):
- Look for `.project/features/<slug>/status`
- If not found: "No feature found for `<slug>`."
- If status is not `in_progress`: "Feature `<slug>` is `<status>`, not in progress."

**If no slug:**
- Scan `.project/features/*/status` for features with status `in_progress`
- If exactly one: use it
- If multiple: present a picker — "Which feature do you want to continue?"
- If none:
  - Check for `planned` features: "No in-progress features. `<slug>` is planned — run `/planning` to review the plan, or update status to `in_progress` and start building."
  - Check for `discovered` features: "No in-progress features. `<slug>` has a discovery — run `/planning` to create a plan."
  - No features at all: "No active features. Run `/discovery` to start something new."

### 2. Read Feature Context

Read the full feature bundle:
- `.project/features/<slug>/discovery.md` — what we're building
- `.project/features/<slug>/plan.md` — how we're building it
- `.project/features/<slug>/todo.md` — current progress

Also read:
- The last 2-3 session summaries in `.project/archive/sessions/` (sorted by filename, most recent first) — for recent context, blockers, and dead ends
- `.project/project.yaml` — for project config

### 3. Sync Todo State

Before picking up work, ensure `todo.md` reflects reality:

- Run `git log --oneline -10` to see recent commits
- Cross-reference commits with todo items — if a commit clearly completes a todo item that isn't checked, check it off
- Write updated `todo.md` to disk

This handles the case where work was done but todo wasn't updated before the session ended.

### 4. Present Resume Status

Display a compact summary:

```
## Resuming: <feature-name>

**Progress:** N/M tasks complete
**Last session:** [1-2 sentence summary from most recent session archive]
**Watch out:** [from Tried & Failed section, if any]

**Completed:**
- [x] [recently completed items — last 2-3]

**Next up:**
- [ ] [first unchecked item]
- [ ] [second unchecked item]

Picking up: <first unchecked item description>
```

**Display rules:**
- Omit "Watch out" if no Tried & Failed in recent sessions
- Show at most 2-3 recently completed items for orientation
- Show at most 2-3 upcoming items
- Keep total output under 15 lines

### 5. Assess Task Complexity

Look at the next unchecked todo item:

- **Simple task** (single concrete action — "add health check endpoint", "update .env.example", "fix import path"): Start building immediately. No plan mode needed.
- **Complex task** (chunk of work — "implement WebSocket audio streaming", "build transaction import pipeline", "set up CI/CD pipeline"): Enter plan mode scoped to this specific task, then build.

**Heuristic:** If the task description maps to a single file change or a well-understood pattern, it's simple. If it requires multiple files, architectural decisions, or you'd want to think through the approach first, it's complex.

### 6. Build

Start working on the next unchecked item. As items are completed:
- Check them off in the in-memory todo state
- Commit code at logical points
- When the current todo item is done, move to the next

Continue until the user stops, runs `/checkpoint`, or all items are complete.

### 7. Feature Completion

If all todo items are checked:

1. Update `.project/features/<slug>/status` to `complete`
2. Announce: "All tasks complete for `<slug>`. Feature marked as complete. It will be archived on next `/checkpoint`."
3. Suggest: "Run `/code-review` to verify before shipping, then `/checkpoint` to archive."

---

## Notes

- This command exists because plan mode clears context — after `/planning` exits and building starts, the next interruption (sleep, checkpoint, crash) means Claude has no structured way to resume. `/continue-build` is that structured resume.
- Todo sync (step 3) is important — it catches the case where work was done but the session ended before todo was updated.
- The "last 2-3 session summaries" in step 2 gives a wider context window than just the most recent session. If a blocker was identified two sessions ago but not resolved, it should still be visible.
- `/continue-build` does NOT write a context tape. That's checkpoint's job. Continue-build is a lightweight "pick up and go" — tapes are for archival at session end.
