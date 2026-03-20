# Checkpoint Resume Command

**Purpose:** Finish an interrupted `/checkpoint` from a fresh session, using the context tape as source material.

**When to use:** After `/checkpoint` was interrupted (Ctrl+C, context compaction, crash) and the state file `.project/.checkpoint_state` exists. Typically discovered via the `/startup` banner.

---

## What This Command Does

When the user runs `/checkpoint-resume`, execute these steps in order.

### 1. Check for State File

Read `.project/.checkpoint_state`.

- **If file does not exist:** Display "Nothing to resume. Checkpoint completed successfully or was never started." and **stop**.
- **If file exists:** Continue. The file contains the tape path and completion status.

### 2. Parse State File

Extract from the state file:
- **Context tape path** — from the `# Context tape:` comment line
- **Session summary path** — from the `# Session summary:` comment line (if present)
- **Summary status** — the `summary:` field (`true` or `false`)

Verify the context tape file exists at the specified path. If it doesn't exist, display an error and stop — something went wrong and manual intervention is needed.

### 3. Resume from Current State

#### If `summary: false` — need summary + feature update + memory

1. **Read the context tape** from the path in the state file
2. **Write session summary:**
   - Generate a 200-400 word session summary from the tape content
   - Use the same timestamp as the tape filename
   - Follow the same template and rules as `/checkpoint` step 3
   - Write to `.project/archive/sessions/`
3. **Update state file** — add summary path, flip `summary: true`
4. **Continue to feature update** (step 4 below)

#### If `summary: true` — need feature update + memory only

1. Skip to feature update (step 4 below)

### 4. Update Feature State

Same logic as `/checkpoint` step 4:

- **Update in-progress feature todos:** Read the context tape to determine what was completed, check off items in `todo.md`
- **Archive completed features:** Move `complete` status feature bundles to `.project/archive/features/`
- **Legacy plans:** Move `status: completed` plans to `.project/archive/plans/`

### 5. Update Memory Files

1. **Read the context tape** (for session knowledge)
2. **Read the session summary** (path from state file, for structured reference)
3. **Find and read existing memory files** — use the same discovery approach as `/checkpoint` step 5:
   ```bash
   find ~/.claude/projects/ -name "MEMORY.md" -path "*$(basename $(pwd))*" 2>/dev/null
   ```
4. **Apply the same decay rules** as `/checkpoint` step 5 (resolved blockers → remove, completed items → remove, superseded decisions → keep current only, etc.)
5. **Enforce memory budget** — hard cap: 400 lines total across all memory files
6. **Apply the same file organization guidance** — split files exceeding ~150 lines, merge small files (<20 lines) covering related topics

### 6. Delete State File

Remove `.project/.checkpoint_state`. Its absence means checkpoint is fully complete.

### 7. Display Budget Report

Show the same checkpoint completion banner as `/checkpoint` step 7:

```
+--------------------------------------------------------------+
|                    CHECKPOINT COMPLETE                        |
+--------------------------------------------------------------+
|  Context tape:      .project/archive/contexts/[filename]     |
|  Session archived:  .project/archive/sessions/[filename]     |
|                                                              |
|  Memory Budget:                                              |
|    MEMORY.md          XX lines                               |
|    [other-file.md]    XX lines                               |
|    ─────────────────────────                                 |
|    Total:             XXX / 400 lines                        |
|    Remaining:         XXX lines                              |
|                                                              |
|  Safe to /clear then /startup                                |
+--------------------------------------------------------------+
```

---

## Notes

- This command is **only useful after an interrupted `/checkpoint`** — it is not a standalone archiving tool
- The context tape is the single source of truth — everything is derived from it
- This command has plenty of context headroom because it starts from a fresh session and reads only the tape + memory files (much smaller than a full conversation)
- If the tape is exceptionally long (2000+ lines), focus synthesis on the latter ~60% — earlier content is more likely to be exploratory or superseded by later discussion
