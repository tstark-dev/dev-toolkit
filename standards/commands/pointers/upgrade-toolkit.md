# Upgrade Toolkit

**Purpose:** Update project to current dev-toolkit standards. Scans, fixes, and refreshes commands in one step.

---

## What It Does

1. **Scan** - Check project structure (dirs, files, templates, schema)
2. **Fix** - Create missing dirs, copy missing files, update templates/schema
3. **Refresh** - Delete all commands, regenerate as pointers to dev-toolkit standards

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

**Required directories:** (from `/srv/dev/tools/dev-toolkit/standards/project-structure.yaml`)
- `.project/plans`
- `.project/features`
- `.project/archive/sessions`
- `.project/archive/contexts`
- `.project/archive/plans`
- `.project/archive/discoveries`
- `.project/archive/features`
- `.project/archive/reviews`
- `.project/archive/audits`
- `.project/archive/ideas`
- `.claude/commands`
- `.claude/hooks`
- `.claude/templates`

**Deprecated directories:**
- `.project/checkpoints`
- `.project/sessions` (moved to `.project/archive/sessions`)
- `.project/discoveries` (moved to `.project/archive/discoveries`)
- `.project/reviews` (moved to `.project/archive/reviews`)
- `.project/ideas` (moved to `.project/archive/ideas`)

```bash
# Create missing
for dir in <required>; do
  [[ ! -d "$dir" ]] && mkdir -p "$dir" && echo "✓ Created $dir"
done

# Handle deprecated — migrate contents if non-empty
for old_dir in sessions discoveries reviews ideas; do
  if [[ -d ".project/$old_dir" ]]; then
    if [[ -n "$(ls -A .project/$old_dir 2>/dev/null)" ]]; then
      mv .project/$old_dir/*.md .project/archive/$old_dir/ 2>/dev/null || true
      echo "✓ Migrated .project/$old_dir/ → .project/archive/$old_dir/"
    fi
    rmdir ".project/$old_dir" 2>/dev/null && echo "✓ Removed empty .project/$old_dir" || echo "⚠ .project/$old_dir has remaining contents - review manually"
  fi
done

# Handle checkpoints (very old)
if [[ -d ".project/checkpoints" ]]; then
  if [[ -z "$(ls -A .project/checkpoints)" ]]; then
    rmdir ".project/checkpoints" && echo "✓ Removed empty .project/checkpoints"
  else
    echo "⚠ .project/checkpoints has contents - review manually"
  fi
fi
```

### 3. Check & Fix Files

**Required files:**
- `.project/project.yaml`
- `CLAUDE.md`
- `README.md`
- `.gitignore`

**Removed files:**
- `.project/session.yaml` — delete if present (knowledge lives in session summaries and memory files now)
- `.project/sessions/latest-summary.md` — delete if present (startup sorts archive/sessions/ by filename)

For missing required files, copy from templates and substitute placeholders.

### 4. Check & Fix Deploy Script

Check if `./deploy` exists at the project root.

**If `./deploy` exists:**
- Grep for `local)` to verify it handles the `local` mode. If missing, note it in the report as a gap — do **not** auto-modify the existing script.

**If `./deploy` is missing:**

Gather required data:
1. Read `.project/project.yaml` for: `service_name`, `type`, and the `deployments` block
2. Check if `Dockerfile` exists at the project root

**If all data is available** (`deployments` block present in project.yaml, `Dockerfile` exists):
- Generate `./deploy` following `/srv/dev/tools/dev-toolkit/standards/deployment.md` (standalone compose model)
- Derive `PROD_HOST`, ports, URLs, and targets from the `deployments` block
- Include `local`, `dev`, and `prod` modes — stub `local` with a helpful message and `exit 1` (do not include Traefik rule generation or other infrastructure concerns)
- Make the script executable: `chmod +x ./deploy`

**If data is missing**, stop and ask before generating:

```
Missing data needed to generate deploy script:

1. Does this project have a Dockerfile? [yes/no]
   (no = local-only or non-containerized; deploy script may not be needed)

2. [if Dockerfile] What ports does the service use?
   Prod port: ____
   Dev port:  ____

3. [if Dockerfile] Does prod target machine_11 (default) or machine_12 (GPU/local)?

4. Does `local` mode apply?
   (i.e., can it run directly without Docker, e.g. `exec python app.py`?)
   If yes, what is the run command?
```

After receiving answers, generate the script accordingly.

### 5. Migrate Legacy Session Files

**Detect old session format:**

Check if `.project/session.yaml` exists — it is now deprecated and should be removed.

```bash
if [[ -f .project/session.yaml ]]; then
  # Preserve any useful state before deletion
  if grep -q 'blockers:' .project/session.yaml; then
    echo "⚠ session.yaml has blockers — review before removing"
    cat .project/session.yaml
  fi
  rm .project/session.yaml
  echo "✓ Removed deprecated session.yaml"
fi

# Remove latest-summary.md pointer if present
rm -f .project/sessions/latest-summary.md 2>/dev/null
rm -f .project/archive/sessions/latest-summary.md 2>/dev/null
```

Check if `.project/status.yaml` exists (old separate status tracking).

```bash
if [[ -f .project/status.yaml ]]; then
  timestamp=$(date +%Y-%m-%d-%H%M)
  mv .project/status.yaml .project/archive/sessions/legacy-status-${timestamp}.yaml
  echo "✓ Archived old status.yaml to archive/sessions/"
  echo "  Note: status.yaml is deprecated - use plans in .project/plans/ for active work tracking"
fi
```

### 6. Check & Fix Gitignore

Ensure `.gitignore` has required entries for ephemeral project files:

```bash
required_entries=(
  ".project/archive/sessions/"
  ".project/archive/contexts/"
)

for entry in "${required_entries[@]}"; do
  if ! grep -qxF "$entry" .gitignore 2>/dev/null; then
    echo "$entry" >> .gitignore
    echo "✓ Added $entry to .gitignore"
  fi
done

# Remove old entries if present
old_entries=(
  ".project/sessions/"
  ".project/session.yaml"
  ".project/status.md"
  ".project/backlog.md"
)

for entry in "${old_entries[@]}"; do
  if grep -qxF "$entry" .gitignore 2>/dev/null; then
    sed -i "\|^${entry}$|d" .gitignore
    echo "✓ Removed old $entry from .gitignore"
  fi
done
```

If `.project/status.md` or `.project/backlog.md` are currently tracked, remove them:

```bash
for tracked_file in .project/status.md .project/backlog.md; do
  if git ls-files --error-unmatch "$tracked_file" &>/dev/null; then
    git rm --cached "$tracked_file"
    echo "✓ Removed $tracked_file from git tracking"
  fi
done
```

### 7. Check & Fix Templates

Check `.claude/templates/review-checklist.md`:
- Missing → Copy from `/srv/dev/tools/dev-toolkit/standards/templates/review-checklist.md`
- Outdated → Update to current version

### 8. Check & Fix Schema

```bash
current=$(cat /srv/dev/tools/dev-toolkit/templates/CURRENT_SCHEMA_VERSION)
project=$(yq e '.schema_version' .project/project.yaml)

if [[ "$project" != "$current" ]]; then
  # Run schema migrations
  dev update-schema
fi
```

### 9. Refresh Commands

**Always performed.** Commands are refreshed on every upgrade. All commands are pointers.

```bash
# Delete all command .md files (will be regenerated as pointers)
rm -f .claude/commands/*.md

# Generate pointer files for all commands
for cmd in /srv/dev/tools/dev-toolkit/standards/commands/pointers/*.md; do
  cmd_name=$(basename "$cmd")
  cmd_title=$(basename "$cmd" .md | sed 's/-/ /g; s/\b\w/\u&/g')
  cat > .claude/commands/$cmd_name << EOF
# $cmd_title

See: /srv/dev/tools/dev-toolkit/standards/commands/pointers/$cmd_name
EOF
done
```

### 10. Report

```
Upgrade Complete

  Project: <name>
  Schema: 2.0 (current)
  ┌───────────────┬────────┐
  │    Area       │ Status │
  ├───────────────┼────────┤
  │ Directories   │ OK     │
  ├───────────────┼────────┤
  │ Files         │ OK     │
  ├───────────────┼────────┤
  │ Deploy script │ OK     │
  ├───────────────┼────────┤
  │ Gitignore     │ OK     │
  ├───────────────┼────────┤
  │ Templates     │ OK     │
  ├───────────────┼────────┤
  │ Schema        │ OK     │
  ├───────────────┼────────┤
  │ Commands      │ N      │
  └───────────────┴────────┘

Changes:
  ✓ Migrated .project/sessions/ → .project/archive/sessions/
  ✓ Removed deprecated session.yaml
  ✓ Updated .gitignore entries
  ✓ Updated schema to 2.0
  ✓ Refreshed N commands
```

If nothing changed:
```
Upgrade Complete

  Project: <name>
  Schema: 2.0 (current)

  All checks passed. Commands refreshed (N files).
```

---

## Legacy Project Upgrade

For projects without dev-toolkit structure:

### 2. Create Full Structure

```bash
# Directories
mkdir -p .project/plans
mkdir -p .project/features
mkdir -p .project/archive/{sessions,contexts,plans,discoveries,features,reviews,audits,ideas}
mkdir -p .claude/{commands,hooks,templates}

# Templates
cp /srv/dev/tools/dev-toolkit/standards/templates/review-checklist.md .claude/templates/review-checklist.md

# Project files
cp /srv/dev/tools/dev-toolkit/standards/schemas/project.yaml .project/project.yaml
# Substitute: {{NAME}}, {{SERVICE_NAME}}, {{DATE}}

cp /srv/dev/tools/dev-toolkit/templates/seed/CLAUDE.md ./CLAUDE.md
cp /srv/dev/tools/dev-toolkit/templates/seed/.gitignore ./.gitignore
```

### 3. Generate Command Pointers

```bash
# Generate pointer files for all commands
for cmd in /srv/dev/tools/dev-toolkit/standards/commands/pointers/*.md; do
  cmd_name=$(basename "$cmd")
  cmd_title=$(basename "$cmd" .md | sed 's/-/ /g; s/\b\w/\u&/g')
  cat > .claude/commands/$cmd_name << EOF
# $cmd_title

See: /srv/dev/tools/dev-toolkit/standards/commands/pointers/$cmd_name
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
    Suggest: mv to .project/archive/discoveries/YYYY-MM-DD-architecture.md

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
    ✓ .project/ structure (plans + features + archive subtree)
    ✓ .claude/ structure (3 directories)
    ✓ project.yaml
    ✓ N command files

  Migrated:
    ✓ ARCHITECTURE.md → .project/archive/discoveries/...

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
