# Startup Command

**Purpose:** Load context from previous sessions and resume work.

---

## What This Command Does

When the user runs `/startup`, execute these four phases in order.

### Phase 1: Gather State

Read the following files. Skip any that don't exist — their absence is normal.

1. **`.project/session.yaml`** — Read ALL fields:
   - `last_topic` — what happened last
   - `focus.task`, `focus.plan_ref`, `focus.files` — what was being worked on
   - `decisions[]` — key decisions from previous sessions
   - `blockers[]` — unresolved blockers
   - `next[]` — planned next actions
   - `notes` — freeform context (gotchas, workarounds, things that didn't work)

2. **`.project/sessions/latest-summary.md`** — Follow the pointer to the actual archive file and read it. If the archive has a "What Didn't Work" section, note it for Phase 3.

3. **`.project/status.md`** — Current work in progress

4. **`.project/backlog.md`** — Remaining work queue

### Phase 2: Check Git State

Run these commands:
- `git branch --show-current`
- `git status --short`
- `git log --oneline -5`

### Phase 3: Present State

Display a structured summary using the format below. **Omit any section where the data is empty** — do not show "Decisions: none" or empty sections.

```
## Session Resume

**Branch:** `main` | **Working tree:** clean
**Last checkpoint:** 2026-02-06

### Focus
Task: <focus.task>
Plan: <focus.plan_ref>
Files: <focus.files as comma-separated list>

### Key Decisions
- <from decisions[]>

### Blockers
- <from blockers[]>

### What Happened Last
<last_topic>

### Watch Out
<1-line summary from "What Didn't Work" section of session archive>

### Next Steps
1. <from next[]>
```

**Display rules:**
- If no session.yaml exists or it only has default/init values, say: "No previous session state found."
- If git working tree is dirty: `**Working tree:** dirty (N uncommitted files)`
- If the session archive has a "What Didn't Work" section, include the "Watch Out" section with a 1-line summary of key dead ends or gotchas.
- If blockers[] is non-empty, always show the Blockers section even if other sections are omitted.

### Phase 4: Recommend Next Action

Determine next command based on project state, then **always end with**:

```
Next: /command because [reason]
```

If `blockers[]` is non-empty, mention blockers before the recommendation:

```
Blockers from last session:
- <blocker 1>
- <blocker 2>

Next: /command because [reason]
```

## State Machine Logic

Determine next command based on project state:

1. **No discovery or plan files exist**
   - Next: `/discovery because no project defined`

2. **Discovery exists, no plan file**
   - Next: `/planning because we need to create an implementation plan`

3. **Plan exists, backlog shows 100% complete**
   - Next: `/discovery because all planned work is complete`

4. **Backlog has outstanding tasks, no status.md**
   - Next: `/backlog fetch because we need to pull the next block`

5. **Status.md exists with incomplete tasks**
   - Next: `/implement because we have work in progress`

**Files to check:**
- Discovery: `.project/discoveries/*.md` or `.project/discovery.md`
- Plan: `.project/plans/*.md`
- Backlog: `.project/backlog.md`
- Status: `.project/status.md`
