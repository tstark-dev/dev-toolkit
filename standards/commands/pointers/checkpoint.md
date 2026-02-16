# Checkpoint Command

**Purpose:** Sync knowledge to memory files, archive the session changelog and context tape, enforce memory budget.

**Key principle:** Memory files are the knowledge base (auto-loaded every conversation). Session archives are the changelog (read only on startup). Context tapes are searchable reference (never auto-loaded). Checkpoint keeps memory current and lean.

---

## What This Command Does

When the user runs `/checkpoint`, execute these steps in order.

### 1. Discover Memory Files

Find the project's Claude memory directory:
- Path pattern: `~/.claude/projects/-<mangled-project-path>/memory/`
- Read every `.md` file in that directory
- Count total lines across all files
- Note: `MEMORY.md` is the index file (always loaded into system prompt). Other files are loaded only when MEMORY.md links to them.

If no memory directory exists, create it and create an empty `MEMORY.md`.

### 2. Update Memory Files (PRIMARY JOB)

This is the most important step. Review your full conversation context and update memory files with new knowledge. Apply these **decay rules** to existing content:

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

### 3. Enforce Memory Budget

**Hard cap: 400 lines total** across all memory files.

After step 2, count total lines. If over 400:
1. Identify the least-actionable content (historical context, verbose explanations)
2. Consolidate: replace multi-line explanations with single-line facts
3. Merge small topic files if they have <20 lines each
4. Re-count. Repeat until under 400.

If you cannot get under 400 without losing critical knowledge, note this in the budget report (step 7) and aim for as close to 400 as possible.

### 4. Archive Completed Plans

Check `.project/plans/` for any plans with `status: completed`:
- Read each plan file to check status line
- If status is "completed", move to `.project/archive/plans/`
- Use Bash `mv` command: `mv .project/plans/plan-name.md .project/archive/plans/`
- Create the archive directory if it doesn't exist
- Skip plans already in archive directory

### 5. Write Slim Session Archive

Create a timestamped markdown file in `.project/archive/sessions/`:

- **Filename format:** `YYYY-MM-DD_HHMMSS.md`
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

### 6. Write Context Tape

Create a context tape in `.project/archive/contexts/` with the **same timestamp** as the session archive:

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

### 7. Display Budget Report

Show the checkpoint completion banner with memory budget info:

```
+--------------------------------------------------------------+
|                    CHECKPOINT COMPLETE                        |
+--------------------------------------------------------------+
|  Session archived:  .project/archive/sessions/[filename]     |
|  Context tape:      .project/archive/contexts/[filename]     |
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

- Does NOT modify status.md or backlog.md (those are working files)
- Memory files are the primary deliverable — session archive is secondary
- Context tape is tertiary — reference material, never loaded automatically
- If memory files don't exist yet, this is a great time to bootstrap them from conversation context
