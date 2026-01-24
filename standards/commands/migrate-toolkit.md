# Migrate to Current Toolkit Standards

**Purpose:** Apply fixes identified by `/audit-toolkit`.

**Requires:** Audit report at `.project/toolkit-audit.yaml`

---

## Execution

### 1. Read Audit Report

Look for `.project/toolkit-audit.yaml`:
- **Not found** → Error: "Run /audit-toolkit first"
- **Found** → Parse YAML

Check report age (from `date` field):
- **< 1 hour** → Proceed
- **≥ 1 hour** → Ask: "Audit is stale. Re-run /audit-toolkit first?"

Check `type` field:
- `standard` → Standard migration
- `legacy` → Legacy migration

---

## Standard Migration

### 2. Fix Directories

Read `directories.missing` list:
```bash
for dir in <missing>; do
  mkdir -p "$dir"
done
```

Read `directories.deprecated` list:
- If empty: `rmdir <dir>`
- If not empty: Ask user what to do with contents

### 3. Refresh Commands

If `commands: REFRESH`:
```bash
rm -f .claude/commands/*.md
cp ~/dev-toolkit/standards/commands/*.md .claude/commands/
```

**If hook blocks:** See [Error Handling](#error-handling) - stop and wait for user.

### 4. Fix Missing Files

Read `files.missing` list:

For each missing file:
- `.project/project.yaml` → Copy from `~/dev-toolkit/standards/schemas/project.yaml`, substitute placeholders
- `.project/session.yaml` → Copy from `~/dev-toolkit/standards/schemas/session.yaml`, substitute placeholders
- `CLAUDE.md` → Copy from `~/dev-toolkit/templates/seed/CLAUDE.md`
- `README.md` → Create minimal placeholder
- `.gitignore` → Copy from `~/dev-toolkit/templates/seed/.gitignore`

### 5. Fix Templates

If `templates: UPDATE` or `templates: MISSING`:
```bash
mkdir -p .claude/templates
cp ~/dev-toolkit/docs/reference/code-review-checklist.md .claude/templates/review-checklist.md
```

### 6. Fix Schema

If `schema.status: UPDATE`:
- Update `schema_version` in `.project/project.yaml` to match `schema.current`
- Run any migrations in `~/dev-toolkit/templates/migrations/` if they exist

### 7. Report & Cleanup

```
Migration complete.

✓ Created directories: .claude/templates
✓ Removed deprecated: .project/checkpoints
✓ Refreshed commands (X files)
✓ Created missing files: .project/session.yaml
✓ Updated templates
✓ Updated schema: 0.9 → 1.0
```

Delete `.project/toolkit-audit.yaml`

---

## Legacy Migration

### 2. Create Structure

```bash
# Directories
mkdir -p .project/{plans,sessions,reviews,discoveries}
mkdir -p .claude/{commands,hooks,templates}

# Commands
cp ~/dev-toolkit/standards/commands/*.md .claude/commands/

# Templates
cp ~/dev-toolkit/docs/reference/code-review-checklist.md .claude/templates/review-checklist.md

# Project files
cp ~/dev-toolkit/standards/schemas/project.yaml .project/project.yaml
# Substitute placeholders: {{NAME}}, {{SERVICE_NAME}}, {{DATE}}

cp ~/dev-toolkit/standards/schemas/session.yaml .project/session.yaml
# Substitute placeholder: {{TIMESTAMP}}

cp ~/dev-toolkit/templates/seed/CLAUDE.md ./CLAUDE.md
cp ~/dev-toolkit/templates/seed/.gitignore ./.gitignore
```

### 3. Migrate Documents

Read `documents` from report:

For each file in `documents.discovery`:
- Ask: Move to `.project/discoveries/YYYY-MM-DD-<name>.md`?

For each file in `documents.plan`:
- Ask: Move to `.project/plans/YYYY-MM-DD-<name>.md`?

For each file in `documents.hybrid`:
- Ask: Where? (discoveries / plans / skip)

### 4. Report & Cleanup

```
Legacy migration complete.

✓ Created .project/ structure
✓ Created .claude/commands/ (X files)
✓ Created project.yaml, session.yaml
✓ Migrated documents:
  - ARCHITECTURE.md → .project/discoveries/...

Skipped:
  - NOTES.md (hybrid)

Next: Run /discovery to set project type
```

Delete `.project/toolkit-audit.yaml`

---

## Error Handling

**Hook blocks file operation:**
- STOP execution
- Tell user:
  ```
  I need you to run this command before I can continue:

  <the blocked command>

  Tell me to "continue" when complete.
  ```
- Wait for user to say "continue"
- Resume from where you left off

**Do NOT:**
- Work around the hook with alternative commands
- Skip the blocked step
- Continue with other items

**File operation fails (non-hook):**
- Show error
- Ask: Retry / Skip / Abort

---

## Important

- **Reads YAML report** - No reasoning, just follows the data
- **Commands always fully refreshed** - rm + cp, no partial updates
- **Deletes audit report when done** - Forces fresh audit next time
