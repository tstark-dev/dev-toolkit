# Migrate to Current Toolkit Standards

**Purpose:** Interactively update project to match current dev-toolkit standards.

**Requirements:** Must run `/audit-toolkit` first.

---

## Before Starting

### 1. Check for Audit Report

Look for `.project/toolkit-audit.md`:
- **Not found** → ERROR
- **Found** → Check timestamp

**If not found:**
```
ERROR: No audit report found

Run /audit-toolkit first to identify what needs updating.
Then run /migrate-toolkit to apply changes.
```
Stop execution.

**If found:**
Read the audit report to determine migration items.

---

### 2. Check Audit Freshness

Compare audit timestamp to current time:
- **< 1 hour old** → Proceed
- **≥ 1 hour old** → Warn and ask

**If stale:**
```
WARNING: Audit report is X hours old

Project may have changed since audit. Re-run /audit-toolkit for accuracy?

Options:
1. Re-run audit first (recommended)
2. Continue with existing audit
3. Cancel migration
```

Wait for user choice.

---

## Migration Flow

### 1. Parse Audit Report

Extract all items flagged as:
- MISSING commands
- OUTDATED commands
- EXTRA directories
- MISPLACED files
- CLAUDE.md issues

Build a migration checklist with these categories.

---

### 2. Present Migration Plan

Show user what will be processed:

```
Migration plan based on audit:

COMMANDS:
  - Add generate-onboarding.md
  - Update planning.md (+73 lines)
  - Update checkpoint.md (+13 lines)

STRUCTURE:
  - Remove .project/checkpoints/ (empty)
  - Move .project/review-template.md → .claude/templates/review-checklist.md
  - Create .claude/templates/ directory

CLAUDE.md:
  - Update project status line
  - Add missing /startup command
  - Add /audit-toolkit command
  - Add /migrate-toolkit command

Total: 9 changes

Process these interactively? (yes/no)
```

Wait for confirmation. If "no", exit.

---

### 3. Process Each Item Interactively

For each migration item, present in this format:

```
[N/TOTAL] <Action Description>

<Context/Explanation>

Options:
1. Apply
2. Skip
3. Show details (diff/preview)
4. Abort migration

Choice:
```

**User must choose for each item.** No defaults, no assumptions.

---

### 4. Action Types

#### A. Add Missing Command

```
[1/9] Add .claude/commands/generate-onboarding.md

Command added to standards: 2026-01-17
Creates comprehensive project context document for Claude sessions.

Options:
1. Apply - Copy from standards
2. Skip - Leave project without this command
3. Show details - View command spec
4. Abort migration

Choice:
```

**If Apply:**
```bash
cp ~/dev-toolkit/standards/commands/generate-onboarding.md .claude/commands/
```

---

#### B. Update Outdated Command

```
[2/9] Update .claude/commands/planning.md

Current: 318 lines (Jan 15, 2026 version)
Latest:  391 lines (Jan 19, 2026 version)
Changes: +73 lines (adds AskUserQuestion approval workflow, WSL path improvements)

WARNING: If you modified this file, changes will be overwritten.

Options:
1. Apply - Overwrite with current standard
2. Skip - Keep existing version
3. Show diff - See exact changes
4. Abort migration

Choice:
```

**If "Show diff":**
```bash
diff -u .claude/commands/planning.md ~/dev-toolkit/standards/commands/planning.md | less
```
Then re-prompt with options 1, 2, 4.

**If Apply:**
```bash
cp ~/dev-toolkit/standards/commands/planning.md .claude/commands/
```

---

#### C. Remove Extra Directory

```
[3/9] Remove .project/checkpoints/

Status: Empty directory (legacy, replaced by sessions/)
Sessions/ is being used for checkpoints (correct location).

Options:
1. Apply - Remove empty directory
2. Skip - Leave directory in place
3. Abort migration

Choice:
```

**If Apply:**
```bash
rmdir .project/checkpoints/
```

---

#### D. Move Misplaced File

```
[4/9] Move .project/review-template.md → .claude/templates/review-checklist.md

File exists in old location, should be in .claude/templates/ per current standards.

Options:
1. Apply - Create templates/ dir and move file
2. Skip - Leave file in current location
3. Show file - View current template
4. Abort migration

Choice:
```

**If Apply:**
```bash
mkdir -p .claude/templates/
mv .project/review-template.md .claude/templates/review-checklist.md
```

---

#### E. Update CLAUDE.md Content

```
[5/9] Update CLAUDE.md project status line

Current: "**Project type not yet determined.** Run /discovery..."
Should be: "# <project-name>" with project description

project.yaml shows: type: cli-tool

Options:
1. Apply - Update to reflect current project type
2. Skip - Leave status line as-is
3. Show full CLAUDE.md - Review entire file
4. Abort migration

Choice:
```

**If Apply:**
- Read seed template CLAUDE.md structure
- Update project's CLAUDE.md appropriately
- Preserve custom content, update boilerplate

---

#### F. Add Missing Commands to CLAUDE.md

```
[6/9] Add /audit-toolkit to CLAUDE.md available commands

Command exists in .claude/commands/ but not listed in CLAUDE.md.

Options:
1. Apply - Add to available commands list
2. Skip - Leave CLAUDE.md unchanged
4. Abort migration

Choice:
```

**If Apply:**
Use Edit tool to add command to "Available Commands" section in alphabetical order.

---

### 5. Track Progress

After each choice, update running totals:

```
Progress: 6/9 items processed
  Applied: 4
  Skipped: 2
  Remaining: 3
```

---

### 6. Final Summary

When all items processed:

```
╔══════════════════════════════════════════════════════════════╗
║              MIGRATION COMPLETE                              ║
╠══════════════════════════════════════════════════════════════╣
║  Total items: 9                                              ║
║  Applied: 7                                                  ║
║  Skipped: 2                                                  ║
╚══════════════════════════════════════════════════════════════╝

CHANGES APPLIED:

Commands:
  ✓ Added generate-onboarding.md
  ✓ Updated planning.md
  ✓ Updated checkpoint.md

Structure:
  ✓ Removed .project/checkpoints/
  ✓ Moved review template to .claude/templates/

CLAUDE.md:
  ✓ Updated project status
  ✓ Added /audit-toolkit command

SKIPPED:
  - discovery.md update (user chose to keep current version)
  - Remove extra directory

──────────────────────────────────────────────────────────────

NEXT STEPS:
  1. Review changes: git diff
  2. Test updated commands
  3. Commit changes: git add -A && git commit -m "Migrate to current dev-toolkit standards"

Delete audit report? (y/n)
```

If yes, remove `.project/toolkit-audit.md`.

---

## Error Handling

**Git working directory not clean:**
```
WARNING: Uncommitted changes detected

Migration will modify project files. Commit or stash changes first?

Options:
1. Continue anyway (not recommended)
2. Abort - let me commit first

Choice:
```

**File operation fails:**
```
ERROR: Failed to copy planning.md

Error: [actual error message]

Options:
1. Retry
2. Skip this item
3. Abort migration

Choice:
```

---

## Important Notes

- **Interactive only** - Every change requires user approval
- **Git is safety net** - User can review with `git diff`, rollback if needed
- **Partial migrations OK** - Can skip items and run again later
- **Idempotent** - Safe to run multiple times
- **No automatic merging** - Overwrites only, user handles conflicts manually

---

## Edge Cases

**User has custom modifications:**
- Show diff, warn about overwrite
- Let user decide
- They can manually merge later if needed

**Multiple items affect same file:**
- Process sequentially
- Each shows current state at that point

**Abort mid-migration:**
- Stop immediately
- Report what was applied so far
- User can review and complete manually
