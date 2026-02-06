# Checkpoint Command

**Purpose:** Archive the current conversation and prepare for session continuity.

---

## What This Command Does

When the user runs `/checkpoint`, you should:

### 1. Archive Session Summary

Create a timestamped markdown file in `.project/sessions/` with a concise summary:

- **Filename format:** `YYYY-MM-DD_HHMMSS.md` (e.g., `2026-01-14_143022.md`)
- **Length:** 500-1500 words

**Format:** Use the template below:

```markdown
# Session Summary

**Date:** YYYY-MM-DD
**Duration:** Xh Ym (estimate from session start to checkpoint)

## What We Discussed
[Prose summary of main topics and context...]

## Decisions Made
- Decision 1 and why
- Decision 2 and why

## What Was Accomplished
- Completed item 1 (include time/velocity if from status.md)
- Completed item 2

## What Didn't Work
- Approach attempted, why it failed, what replaced it
- Error hit, root cause, workaround (if any)
[Include dead ends, abandoned approaches, unexpected errors. This is expensive context to re-derive.]

## Current State
[Where we are now - reference status.md if it exists, include velocity metrics if available]

## State Snapshot
- **Branch:** `<current git branch>`
- **Working tree:** clean | dirty (<list uncommitted files if dirty>)
- **Active files:** <3-8 files most worked on this session>
- **Active plan:** <path to plan file, or "none">
- **Blockers:** <list, or "none">

## Next Steps
[What to do next - e.g., continue with status.md, run /backlog, etc.]
```

**Note:** Bracketed items [like this] are examples - replace with actual content.

**CRITICAL:** Generate an actual concise summary, not a placeholder. You have full context of this session.

### 2. Archive Completed Plans

Check `.project/plans/` for any plans with `status: completed`:
- Read each plan file to check status line
- If status is "completed", move to `.project/plans/archive/`
- Use Bash `mv` command: `mv .project/plans/plan-name.md .project/plans/archive/`
- Skip plans already in archive directory
- This is a cleanup step - ensures old completed plans don't clutter active plans list

### 3. Generate Last Topic Recap

Generate a 2-sentence recap of the last topic discussed in this session:
- First sentence: What was discussed (problem/context/topic)
- Second sentence: What action was taken (decision made, file created, work completed)
- Be factual and concise
- Focus on the last substantive topic before the /checkpoint command

**Example format:**
> "We discussed that the voice-assistant-server requires PAO to expose a POST /process endpoint that doesn't currently exist, and confirmed it's not in the backlog, plans, or existing ideas. I created an idea file capturing the complete contract from voice-assistant-server, including the request/response format, PAO's responsibilities for command interpretation and tool execution, and implementation considerations."

### 4. Update session.yaml

Update `.project/session.yaml` with ALL fields populated from session context:

```yaml
last_updated: "2026-01-26T15:30:00-07:00"
update_source: "checkpoint"
last_topic: "We discussed X. I did Y."
mode: idle
focus:
  task: "What was being actively worked on, or empty string"
  plan_ref: "Path to active plan file, or empty string"
  files:
    - "src/file1.py"
    - "src/file2.py"
decisions:
  - "Used structlog over stdlib logging — structured JSON output needed for OTel"
  - "Kept processors in monorepo — shared types make separate repos painful"
blockers:
  - "Waiting on HA API token refresh — need to check with admin"
next:
  - "Wire up timer processor to intent router"
  - "Add integration tests for ha_command query flow"
  - "Review PR #14 feedback"
notes: |
  vLLM sometimes returns empty completions on first request after cold start.
  Workaround: retry once with 500ms delay. Not worth fixing upstream.
```

**Rules:**
- Populate EVERY field. Use `""` for empty strings, `[]` for empty lists — never omit a field.
- `last_topic` — 2-sentence recap from step 3
- `last_updated` / `update_source` — current timestamp + "checkpoint"
- `mode` — always set to `idle` (session is ending)
- `focus.task` — what was being actively worked on (or `""`)
- `focus.plan_ref` — path to active plan file (or `""`)
- `focus.files` — 3-8 files most actively worked on this session (or `[]`)
- `decisions[]` — flat string list in "Decision — reasoning" format
- `blockers[]` — flat string list of anything blocking progress (or `[]`)
- `next[]` — 2-5 concrete next actions, priority ordered
- `notes` — freeform: things that didn't work, gotchas, workarounds, environment quirks (or `""`)
- Carry forward unresolved decisions/blockers from previous session.yaml if they still apply

### 5. Update Pointer File

Create or overwrite `.project/sessions/latest-summary.md` with a pointer to the archive:

```markdown
# Latest Session

See: .project/sessions/YYYY-MM-DD_HHMMSS.md
```

Replace `YYYY-MM-DD_HHMMSS.md` with the actual archive filename created in step 1.

### 6. Display Completion Banner

After all checkpoint files are written, display this banner:

```
+--------------------------------------------------------------+
|                    CHECKPOINT COMPLETE                        |
+--------------------------------------------------------------+
|  Session archived to: .project/sessions/[filename]           |
|  Session state saved to: .project/session.yaml               |
|                                                              |
|  It is now safe to:                                          |
|    1. Run /clear then /startup to continue with fresh context|
|    2. Close this session                                     |
+--------------------------------------------------------------+
```

Replace `[filename]` with the actual session archive filename created.

**Important:** Show ONLY the banner. Do not add additional explanatory text before or after the banner.

---

## Notes

- Does NOT modify status.md or backlog.md (those are working files)
- Focus on capturing conversation context for continuity
- Startup will follow the pointer in latest-summary.md to read the archive
