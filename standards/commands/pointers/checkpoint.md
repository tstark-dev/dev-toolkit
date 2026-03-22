# Checkpoint Command

**Purpose:** Archive conversation, sync knowledge to memory files, enforce memory budget.

**Key principle:** Write the hardest-to-recover artifacts first while context is fullest. The context tape is irreplaceable once context compacts — it goes first. Summary and memory updates require LLM synthesis but can be reconstructed from the tape if interrupted.

**Resilience model:** A state file tracks progress. If checkpoint is interrupted (Ctrl+C, compaction, crash), `/checkpoint-resume` picks up where it left off using the tape as source material.

---

## What This Command Does

When the user runs `/checkpoint`, execute these steps **in this exact order**.

### 1. Write Context Tape (FIRST — mechanical, no LLM synthesis)

Create a context tape in `.project/archive/contexts/`:

- **Filename format:** `YYYY-MM-DD_HHMMSS.md`
- **Purpose:** Searchable record of the full conversation dialogue

**Format rules:**
- **Include:** User messages and Claude's prose responses only
- **Exclude:** All tool calls, tool output, and system messages — cut entirely
- What Claude says *before* a tool call gives the intent; what Claude says *after* gives the result. The tool invocation itself is noise in hindsight.
- Chronological order, clear `USER:` / `CLAUDE:` delineation
- Horizontal rules (`---`) between exchanges for readability
- No line cap — excluding tool content is the size control; remaining dialogue is naturally compact

**Context tapes are write-once** — never edited after creation, always searchable.

### 2. Create State File

Immediately after the tape is written, create `.project/.checkpoint_state`:

```yaml
# Checkpoint was interrupted. Run /checkpoint-resume to finish.
# Context tape: .project/archive/contexts/YYYY-MM-DD_HHMMSS.md
summary: false
```

This file tracks checkpoint progress. Its existence means checkpoint is incomplete.

### 3. Write Slim Session Summary (LLM synthesis — scoped to this session)

Create a timestamped markdown file in `.project/archive/sessions/`:

- **Filename format:** `YYYY-MM-DD_HHMMSS.md` (same timestamp as the context tape)
- **Length:** 200-400 words max. This is a changelog, not a narrative.

**Template:**

```markdown
# Session: YYYY-MM-DD

## Changed
- [concrete changes made — files created/modified, features wired, bugs fixed]

## Decided
- [decision — one-line rationale]

## Tried & Failed
- [approach — why it failed]

## Blockers
- [unresolved blockers, if any]

## Next
- [2-3 prioritized actions]
```

**Rules:**
- Omit empty sections entirely
- No "What We Discussed" prose — that's what memory files are for
- Focus on facts another agent needs to avoid wasted work
- "Tried & Failed" is the most valuable section — dead ends are expensive to re-derive

**After writing the summary,** update the state file:

```yaml
# Checkpoint was interrupted. Run /checkpoint-resume to finish.
# Context tape: .project/archive/contexts/YYYY-MM-DD_HHMMSS.md
# Session summary: .project/archive/sessions/YYYY-MM-DD_HHMMSS.md
summary: true
```

### 4. Update Feature State

**Update in-progress feature todos:** For features with status `in_progress`:
- Read `.project/features/<slug>/todo.md`
- Check off items that were completed during this session
- Write updated `todo.md` to disk

**Archive completed features:** Scan `.project/features/*/status` for any feature with status `complete`:
- Move the entire feature bundle directory to `.project/archive/features/<slug>/`
- Create `.project/archive/features/` if it doesn't exist

**Legacy plans (fallback):** Check `.project/plans/` for any plans with `status: completed`:
- Read each plan file to check status line
- If status is "completed", move to `.project/archive/plans/`
- Create the archive directory if it doesn't exist
- Skip plans already in archive directory

### 5. Update Memory Files (heaviest LLM work — last)

Find the project's Claude memory directory. The path uses a mangled version of the project's absolute path:

```bash
# Discover the memory directory — don't guess the mangling
find ~/.claude/projects/ -name "MEMORY.md" -path "*$(basename $(pwd))*" 2>/dev/null
```

If no result, try listing `~/.claude/projects/` and match by project name substring. If still no match, create the directory structure.

- Read every `.md` file in the memory directory
- Count total lines across all files
- Note: `MEMORY.md` is the index file (always loaded into system prompt). Other files are loaded only when MEMORY.md links to them.

If no memory directory exists, create it and create an empty `MEMORY.md`.

Review your full conversation context and update memory files with new knowledge. Apply these **decay rules** to existing content:

| Content type | Action |
|---|---|
| Resolved blockers | Remove (unless resolution is a recurring gotcha) |
| Completed work items | Remove from upcoming/current state sections |
| Superseded decisions | Keep only current state, drop history |
| Historical narratives | Replace with actionable facts |
| Duplicates across files | Keep in the most specific file, remove from others |
| Stale file/path references | Update or remove |
| Temporary debugging notes | Remove |

**What to add:**
- New architectural decisions or patterns
- New gotchas or workarounds discovered
- Updated current state (what's wired, what's stubbed)
- New environment/config knowledge
- Updated file references if code moved

**What NOT to put in memory:**
- Session-specific narrative ("today we discussed...")
- Completed task lists
- Decisions that only matter for historical record (put in session archive instead)

**Memory file organization:** Split into multiple files when a single file exceeds ~150 lines or when topics are clearly independent (e.g., architecture vs. deployment gotchas vs. API patterns). Merge small files (<20 lines) that cover related topics.

**Enforce memory budget — hard cap: 400 lines total** across all memory files.

After updating, count total lines. If over 400:
1. Identify the least-actionable content (historical context, verbose explanations)
2. Consolidate: replace multi-line explanations with single-line facts
3. Merge small topic files if they have <20 lines each
4. Re-count. Repeat until under 400.

If you cannot get under 400 without losing critical knowledge, note this in the budget report (step 7) and aim for as close to 400 as possible.

### 6. Delete State File

Remove `.project/.checkpoint_state`. Its absence means checkpoint completed successfully.

> **Use the relative path:** `rm .project/.checkpoint_state` — the existing permission rule allows this exact command but will block absolute paths, preventing one project's session from deleting another project's state file.

### 7. Display Budget Report

Show the checkpoint completion banner with memory budget info:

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

**Rules:**
- List every memory file with its line count
- Show total vs budget (400)
- If over budget, show `⚠ OVER BUDGET by XX lines` instead of remaining
- Show ONLY the banner — no additional explanatory text before or after

---

## Notes

- The context tape is the most critical artifact — it's written first because it cannot be reconstructed after context compaction
- If checkpoint is interrupted after the tape is written, `/checkpoint-resume` can finish the job from a fresh session
- If memory files don't exist yet, this is a great time to bootstrap them from conversation context
- Todo updates happen here because checkpoint is the formal "end of session" — it ensures the durable copy on disk matches what was actually done
