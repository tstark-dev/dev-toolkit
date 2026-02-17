# Startup Command

**Purpose:** Resume work with minimal context overhead. Memory files are already loaded — present only the delta.

**Key principle:** Memory files (architecture, patterns, gotchas, decisions) are auto-loaded into every conversation's system prompt. Startup does NOT re-present that knowledge. It presents only: what changed last session, what's blocked, and what to do next.

---

## What This Command Does

When the user runs `/startup`, execute these phases in order.

### Phase 0: Check for Interrupted Checkpoint

Check if `.project/.checkpoint_state` exists.

If it does, display this banner **before any other output**:

```
#############################################
### CHECKPOINT RECOVERY FILE PRESENT      ###
### RUN /checkpoint-resume TO FINISH      ###
#############################################
```

Do NOT stop — continue with normal startup output below. The user decides when to act on it.

### Phase 1: Gather Delta

Read the following files. Skip any that don't exist — their absence is normal.

1. **Latest session summary** — Read the last file (sorted by name) in `.project/archive/sessions/`. Note "Tried & Failed" section if present.
2. **`.project/status.md`** — Current work in progress (skim for active tasks)
3. **`.project/backlog.md`** — Remaining work queue (skim for completion %)

If no session summary exists in `archive/sessions/`, say: "No previous session found. Starting fresh."

**Context tape awareness:** If the user asks about something specific from a previous session, search `.project/archive/contexts/` via grep before asking the user to repeat themselves.

### Phase 2: Check Live State

Run these commands:
- `git branch --show-current`
- `git status --short`
- `git log --oneline -5`

### Phase 3: Present Compact Resume

Display a structured summary. **Target: ~10-15 lines of output.** If you're writing more than that, you're re-presenting knowledge that's already in memory files.

```
## Resume

**Branch:** `main` | **Tree:** clean | **Last:** YYYY-MM-DD

> [last_topic — 1-2 sentences from session summary]

**Blockers:** [list, or omit section]
**Watch out:** [1-line from Tried & Failed, or omit section]
**History:** N session tapes in .project/archive/contexts/ — searchable for specific details

**Next steps:**
1. [from Next section of session summary]
2. [from Next section of session summary]

Next: /command because [reason]
```

**Display rules:**
- If no session summary exists, say: "No previous session found. Starting fresh."
- If git tree is dirty: `**Tree:** dirty (N files)`
- Omit any section with no data — do NOT show empty sections
- Only show the **History** line if context tapes exist
- Do NOT include: architecture overview, key decisions, configuration details, file listings, or anything that's already in memory files
- The "Watch out" line is critical — surface dead ends from the last session so they aren't repeated

### Phase 4: Recommend Next Action

Determine next command based on project state. Always end the output with:

```
Next: /command because [reason]
```

If blockers are present in the session summary, mention them before the recommendation.

## State Machine Logic

Determine next command based on project state:

1. **No discovery or plan files exist**
   → `Next: /discovery because no project defined`

2. **Discovery exists, no plan file**
   → `Next: /planning because we need to create an implementation plan`

3. **Plan exists, backlog shows 100% complete**
   → `Next: /discovery because all planned work is complete`

4. **Backlog has outstanding tasks, no status.md**
   → `Next: /backlog fetch because we need to pull the next block`

5. **Status.md exists with incomplete tasks**
   → `Next: /implement because we have work in progress`

6. **Blockers are present** (checked before all above)
   → Address blockers first, then fall through to the appropriate state above

**Files to check:**
- Discovery: `.project/archive/discoveries/*.md` or `.project/discovery.md`
- Plan: `.project/plans/*.md`
- Backlog: `.project/backlog.md`
- Status: `.project/status.md`
