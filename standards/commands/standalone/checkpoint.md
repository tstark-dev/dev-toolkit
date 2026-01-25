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

## Current State
[Where we are now - reference status.md if it exists, include velocity metrics if available]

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

### 3. Update Pointer File

Create or overwrite `.project/sessions/latest-summary.md` with a pointer to the archive:

```markdown
# Latest Session

See: .project/sessions/YYYY-MM-DD_HHMMSS.md
```

Replace `YYYY-MM-DD_HHMMSS.md` with the actual archive filename created in step 1.

### 4. Display Completion Banner

After all checkpoint files are written, display this banner:

```
╔══════════════════════════════════════════════════════════════╗
║                    CHECKPOINT COMPLETE                       ║
╠══════════════════════════════════════════════════════════════╣
║  Session archived to: .project/checkpoints/[filename]        ║
║                                                              ║
║  It is now safe to:                                          ║
║    1. Run /clear then /startup to continue with fresh context║
║    2. Close this session                                     ║
╚══════════════════════════════════════════════════════════════╝
```

Replace `[filename]` with the actual checkpoint filename created.

**Important:** Show ONLY the banner. Do not add additional explanatory text before or after the banner.

---

## Notes

- Does NOT modify status.md or backlog.md (those are working files)
- Focus on capturing conversation context for continuity
- Startup will follow the pointer in latest-summary.md to read the archive
