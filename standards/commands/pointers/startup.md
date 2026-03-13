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

Determine next command based on project state. Check `.project/features/` first; fall back to old paths if it doesn't exist.

### Feature Bundle State Machine (primary)

Scan `.project/features/*/status` files:

1. **`in_progress` feature found**
   → List in-progress features, show todo.md progress (checked/total items)
   → `Next: continue building <feature-slug> — review todo.md and pick up where you left off`

2. **`planned` feature found (no in_progress)**
   → `Next: review plan for <feature-slug> and start building`
   → Show plan.md filename for reference

3. **`discovered` feature found (no planned or in_progress)**
   → `Next: enter plan mode — discovery exists for <feature-slug> but plan was never created; re-run /discovery to generate plan, or enter plan mode manually`

4. **No features at all**
   → `Next: /discovery because no active feature`

### Legacy Fallback (old structure)

If `.project/features/` does not exist, use old logic:

1. **Blockers present** (checked first)
   → Address blockers, then fall through to appropriate state

2. **No discovery and no plan exist**
   → `Next: /discovery because no project defined`

3. **Discovery exists, no plan**
   → `Next: enter plan mode — discovery doc exists but plan was never created; re-run /discovery to generate plan, or enter plan mode manually`

4. **Plan exists**
   → `Next: review plan + git log and continue building`
     (Present plan filename and last few git commits as orientation)

**Legacy files to check:**
- Discovery: `.project/archive/discoveries/*.md` or `.project/discovery.md`
- Plan: `.project/plans/*.md`
