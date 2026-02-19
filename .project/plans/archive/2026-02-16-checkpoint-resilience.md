# Checkpoint Resilience

**Created:** 2026-02-16
**Status:** completed

## Goal

Restructure `/checkpoint` to be resilient against context compaction. The context tape — the hardest artifact to recover — gets written first while context is fullest. A state file enables recovery if the process is interrupted. A new `/checkpoint-resume` command picks up where checkpoint left off from a fresh session.

## Context

Current checkpoint ordering front-loads expensive LLM work (memory analysis, memory updates, budget enforcement) before writing the context tape. If context is already near compaction when `/checkpoint` runs, the tape may never get written, or the summary/memory work runs against lossy compressed context. The fix: reorder so the cheapest-but-most-irreplaceable artifact (tape) goes first, then progressively more LLM-intensive work, with a state file tracking progress so interruptions are recoverable.

## Design Decisions

1. **Execution order:** tape → summary → archive plans → memory updates → budget → banner
2. **State file:** `.project/.checkpoint_state` — created after tape write, deleted after memory update completes
3. **State file is self-documenting:** includes comments explaining what it is, what to do, and paths to completed artifacts
4. **State file has one field:** `summary: false|true` — tape is implicit (file wouldn't exist without it), memory completion = delete file
5. **`/checkpoint-resume`:** new command that reads the state file, picks up at the first incomplete step, uses the tape + memory files as input
6. **`/startup` awareness:** if `.project/.checkpoint_state` exists, display a hard-to-miss banner before the normal resume output

## Implementation Steps

### 1. Rewrite `standards/commands/pointers/checkpoint.md`

Restructure the command spec with new ordering:

**Step 1: Write Context Tape** (mechanical, no LLM synthesis)
- Same format as current step 6
- Same timestamp naming convention
- This is the FIRST thing that happens

**Step 2: Create State File**
- Write `.project/.checkpoint_state` immediately after tape
- Initial contents:
  ```yaml
  # Checkpoint was interrupted. Run /checkpoint-resume to finish.
  # Context tape: .project/archive/contexts/YYYY-MM-DD_HHMMSS.md
  summary: false
  ```

**Step 3: Write Slim Session Summary** (LLM synthesis, scoped to this session)
- Same format as current step 5
- Same 200-400 word target
- After writing, update state file to add summary path and flip `summary: true`:
  ```yaml
  # Checkpoint was interrupted. Run /checkpoint-resume to finish.
  # Context tape: .project/archive/contexts/YYYY-MM-DD_HHMMSS.md
  # Session summary: .project/archive/sessions/YYYY-MM-DD_HHMMSS.md
  summary: true
  ```

**Step 4: Archive Completed Plans**
- Same as current step 4
- Quick filesystem operation, no LLM needed

**Step 5: Update Memory Files** (heaviest LLM work)
- Same discover/update/decay logic as current steps 1-2
- Same budget enforcement as current step 3

**Step 6: Delete State File**
- Remove `.project/.checkpoint_state`
- Its absence = checkpoint completed successfully

**Step 7: Display Budget Report**
- Same banner as current step 7

- File: `standards/commands/pointers/checkpoint.md`

### 2. Create `standards/commands/pointers/checkpoint-resume.md`

New command spec:

**Behavior:**
1. Check for `.project/.checkpoint_state` — if absent, display "Nothing to resume." and stop
2. Read the state file to determine what's done and what's left
3. Read the tape path from state file comments (no guessing)
4. If `summary: false`:
   - Read the context tape
   - Generate session summary from tape content
   - Write summary to `archive/sessions/` with same timestamp as tape
   - Update state file: add summary path, flip `summary: true`
5. If `summary: true`:
   - Skip summary (already done)
6. Proceed to memory update:
   - Read the context tape (for session knowledge)
   - Read the session summary (for structured reference)
   - Read existing memory files
   - Apply same update/decay/budget logic as checkpoint step 5
7. Delete state file
8. Display budget report banner

- File: `standards/commands/pointers/checkpoint-resume.md`

### 3. Create pointer file for `/checkpoint-resume` in dev-toolkit

Add the pointer command file so dev-toolkit itself has the command.

- File: `.claude/commands/checkpoint-resume.md`

### 4. Update `standards/commands/pointers/startup.md`

Add checkpoint recovery awareness to Phase 1 (before Gather Delta):

**Phase 0: Check for Interrupted Checkpoint**
- Check if `.project/.checkpoint_state` exists
- If yes, display banner:
  ```
  #############################################
  ### CHECKPOINT RECOVERY FILE PRESENT      ###
  ### RUN /checkpoint-resume TO FINISH      ###
  #############################################
  ```
- Continue with normal startup output (do NOT stop — user decides when to act on it)

- File: `standards/commands/pointers/startup.md`

### 5. Update checkpoint hook to handle new flow

The hook validates checkpoint output. It needs to:
- Still validate session summary + context tape exist
- Still check required sections and word count
- Additionally: verify `.checkpoint_state` does NOT exist (if it does, checkpoint didn't fully complete)
- Adjust validation order to match new artifact order (tape first, then summary)

- File: `.claude/hooks/checkpoint.sh`

### 6. Update `CLAUDE.md` and seed template

Add `/checkpoint-resume` to the Available Commands lists.

- File: `CLAUDE.md` (dev-toolkit's own)
- File: `templates/seed/CLAUDE.md`

### 7. Register `/checkpoint-resume` in `bin/dev init`

No changes needed — `bin/dev init` already loops over all files in `standards/commands/pointers/` and generates pointer files automatically. Adding the spec file in step 2 is sufficient.

## Files to Change

- `standards/commands/pointers/checkpoint.md` — Rewrite with new ordering + state file
- `standards/commands/pointers/checkpoint-resume.md` — New file: resume command spec
- `standards/commands/pointers/startup.md` — Add Phase 0 checkpoint recovery check
- `.claude/commands/checkpoint-resume.md` — New pointer file for dev-toolkit itself
- `.claude/hooks/checkpoint.sh` — Update validation for new flow
- `CLAUDE.md` — Add `/checkpoint-resume` to command list
- `templates/seed/CLAUDE.md` — Add `/checkpoint-resume` to command list

## Risks/Considerations

- **Timestamp coordination:** The state file stores the tape path explicitly, so `/checkpoint-resume` doesn't need to infer timestamps. Clean.
- **Hook timing:** The checkpoint hook runs after the command completes. If checkpoint is interrupted (Ctrl+C), the hook won't run, which is correct — the state file handles recovery instead.
- **Existing projects:** `/upgrade-toolkit` will pick up the new pointer file automatically since it regenerates all pointers from `standards/commands/pointers/`.
- **Two old plan files** in `.project/plans/` (`medium-severity-fixes.md`, `code-review-fixes.md`) — unrelated to this work, should be reviewed separately.

## Testing Plan

- Run `/checkpoint` on dev-toolkit, verify tape is written first
- Simulate interruption: run `/checkpoint`, Ctrl+C after tape write, verify state file exists with correct content
- Run `/checkpoint-resume` from fresh session, verify it completes summary + memory
- Run `/startup` with state file present, verify banner appears
- Run `/checkpoint` end-to-end without interruption, verify state file is cleaned up
- Run `/checkpoint-resume` with no state file, verify "Nothing to resume" message
