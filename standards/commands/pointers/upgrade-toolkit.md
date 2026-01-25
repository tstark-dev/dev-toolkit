# Upgrade Toolkit

**Purpose:** Update project to current dev-toolkit standards. Scans, fixes, and refreshes commands in one step.

---

## What It Does

1. **Scan** - Check project structure (dirs, files, templates, schema)
2. **Fix** - Create missing dirs, copy missing files, update templates/schema
3. **Refresh** - Delete all commands, copy fresh from standards, create pointer for upgrade-toolkit

---

## Execution

### 1. Check Project Type

```
.project/project.yaml exists?
.claude/commands/ exists?
```

- **Both exist** → Standard upgrade
- **Either missing** → Legacy project (full setup)

---

## Standard Upgrade

### 2. Check & Fix Directories

**Required directories:** (from `~/dev-toolkit/standards/project-structure.yaml`)
- `.project/plans`
- `.project/sessions`
- `.project/reviews`
- `.project/discoveries`
- `.project/ideas`
- `.claude/commands`
- `.claude/hooks`
- `.claude/templates`

**Deprecated directories:**
- `.project/checkpoints`

```bash
# Create missing
for dir in <required>; do
  [[ ! -d "$dir" ]] && mkdir -p "$dir" && echo "✓ Created $dir"
done

# Handle deprecated
for dir in <deprecated>; do
  if [[ -d "$dir" ]]; then
    if [[ -z "$(ls -A $dir)" ]]; then
      rmdir "$dir" && echo "✓ Removed empty $dir"
    else
      echo "⚠ $dir has contents - review manually"
    fi
  fi
done
```

### 3. Check & Fix Files

**Required files:**
- `.project/project.yaml`
- `.project/session.yaml`
- `CLAUDE.md`
- `README.md`
- `.gitignore`

For missing files, copy from templates and substitute placeholders.

### 4. Check & Fix Gitignore

Ensure `.gitignore` has required entries for ephemeral project files:

```bash
required_entries=(
  ".project/sessions/"
  ".project/status.md"
)

for entry in "${required_entries[@]}"; do
  if ! grep -qxF "$entry" .gitignore 2>/dev/null; then
    echo "$entry" >> .gitignore
    echo "✓ Added $entry to .gitignore"
  fi
done
```

If `.project/status.md` is currently tracked, remove it:

```bash
if git ls-files --error-unmatch .project/status.md &>/dev/null; then
  git rm --cached .project/status.md
  echo "✓ Removed .project/status.md from git tracking"
fi
```

### 5. Check & Fix Templates

Check `.claude/templates/review-checklist.md`:
- Missing → Copy from `~/dev-toolkit/docs/reference/code-review-checklist.md`
- Outdated → Update to current version

### 6. Check & Fix Schema

```bash
current=$(cat ~/dev-toolkit/templates/CURRENT_SCHEMA_VERSION)
project=$(yq e '.schema_version' .project/project.yaml)

if [[ "$project" != "$current" ]]; then
  # Run schema migrations
  dev update-schema
fi
```

### 7. Refresh Commands

**Always performed.** Commands are refreshed on every upgrade.

```bash
# Delete existing commands (except pointers)
for cmd in .claude/commands/*.md; do
  if [[ ! -f "$cmd" ]]; then continue; fi
  # Skip pointer files (they contain "See: ~/dev-toolkit/standards/commands/pointers/")
  if ! grep -q "See: ~/dev-toolkit/standards/commands/pointers/" "$cmd" 2>/dev/null; then
    rm -f "$cmd"
  fi
done

# Copy standalone commands (full copies)
cp ~/dev-toolkit/standards/commands/standalone/*.md .claude/commands/

# Create/update pointers for pointer commands
for cmd in ~/dev-toolkit/standards/commands/pointers/*.md; do
  cmd_name=$(basename "$cmd")
  cat > .claude/commands/$cmd_name << EOF
# $(basename "$cmd" .md | sed 's/-/ /g')

See: ~/dev-toolkit/standards/commands/pointers/$cmd_name
EOF
done
```

### 8. Report

```
Upgrade Complete

  Project: <name>
  Schema: 1.0 (current)
  ┌─────────────┬────────┐
  │    Area     │ Status │
  ├─────────────┼────────┤
  │ Directories │ OK     │
  ├─────────────┼────────┤
  │ Files       │ OK     │
  ├─────────────┼────────┤
  │ Gitignore   │ OK     │
  ├─────────────┼────────┤
  │ Templates   │ OK     │
  ├─────────────┼────────┤
  │ Schema      │ OK     │
  ├─────────────┼────────┤
  │ Commands    │ 12     │
  └─────────────┴────────┘

Changes:
  ✓ Created .project/ideas
  ✓ Added .project/status.md to .gitignore
  ✓ Updated review-checklist.md
  ✓ Refreshed 12 commands
```

If nothing changed:
```
Upgrade Complete

  Project: <name>
  Schema: 1.0 (current)

  All checks passed. Commands refreshed (12 files).
```

---

## Legacy Project Upgrade

For projects without dev-toolkit structure:

### 2. Create Full Structure

```bash
# Directories
mkdir -p .project/{plans,sessions,reviews,discoveries,ideas}
mkdir -p .claude/{commands,hooks,templates}

# Templates
cp ~/dev-toolkit/docs/reference/code-review-checklist.md .claude/templates/review-checklist.md

# Project files
cp ~/dev-toolkit/standards/schemas/project.yaml .project/project.yaml
# Substitute: {{NAME}}, {{SERVICE_NAME}}, {{DATE}}

cp ~/dev-toolkit/standards/schemas/session.yaml .project/session.yaml
# Substitute: {{TIMESTAMP}}

cp ~/dev-toolkit/templates/seed/CLAUDE.md ./CLAUDE.md
cp ~/dev-toolkit/templates/seed/.gitignore ./.gitignore
```

### 3. Copy Commands

```bash
# Copy standalone commands (full copies)
cp ~/dev-toolkit/standards/commands/standalone/*.md .claude/commands/

# Create pointers for pointer commands
for cmd in ~/dev-toolkit/standards/commands/pointers/*.md; do
  cmd_name=$(basename "$cmd")
  cat > .claude/commands/$cmd_name << EOF
# $(basename "$cmd" .md | sed 's/-/ /g')

See: ~/dev-toolkit/standards/commands/pointers/$cmd_name
EOF
done
```

### 4. Scan for Existing Documents

Look for markdown files that might be discovery/plan documents:

```bash
find . -maxdepth 2 -name "*.md" -not -path "./.project/*" -not -path "./.claude/*"
```

For each file found:
- Read content
- Classify as: DISCOVERY / PLAN / HYBRID / OTHER
- Suggest migration location

```
Found existing documents:

  ARCHITECTURE.md → Looks like discovery
    Suggest: mv to .project/discoveries/YYYY-MM-DD-architecture.md

  TODO.md → Looks like plan
    Suggest: mv to .project/plans/YYYY-MM-DD-todo.md

  NOTES.md → Hybrid (has both discovery and plan content)
    Suggest: Review manually

Move these files? (y/n/skip each)
```

### 5. Report

```
Legacy Upgrade Complete

  Project: <name>

  Created:
    ✓ .project/ structure (5 directories)
    ✓ .claude/ structure (3 directories)
    ✓ project.yaml, session.yaml
    ✓ 12 command files

  Migrated:
    ✓ ARCHITECTURE.md → .project/discoveries/...

  Skipped:
    - NOTES.md (hybrid - review manually)

  Next: Run /discovery to set project type
```

---

## Error Handling

**Hook blocks file operation:**
- STOP execution
- Tell user:
  ```
  I need you to run this command before I can continue:

  <the blocked command with full absolute paths>

  Tell me to "continue" when complete.
  ```
- Wait for user to say "continue"
- Resume from where you left off

**Do NOT:**
- Work around the hook with alternative commands
- Skip the blocked step
- Continue with other items

---

## Important

- **Single command** - No separate audit step needed
- **Idempotent** - Safe to run multiple times
- **Commands always refreshed** - Every upgrade gets latest commands
- **Git is your safety net** - Use `git diff` to review changes
- **upgrade-toolkit is a pointer** - Always runs latest version from dev-toolkit
