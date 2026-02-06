# Migrating Projects to Current Standards

**Purpose:** Guide for updating existing projects to match current dev-toolkit standards.

---

## Automated Migration (Recommended)

Dev-toolkit provides a single command for migration:

```bash
/upgrade-toolkit
```

This command:
1. **Scans** - Checks project structure (dirs, files, templates, schema)
2. **Fixes** - Creates missing dirs, copies missing files, updates templates/schema
3. **Refreshes** - Deletes all commands and copies fresh from standards

Every run gets the latest commands. Git is your safety net - use `git diff` to review changes.

---

## What Gets Migrated

### Command Model

Projects get **pointer files** in `.claude/commands/` that reference specs in `~/dev-toolkit/standards/commands/pointers/`. This ensures:
- Spec changes are instantly live in all projects
- No need to run `/upgrade-toolkit` just to pick up spec edits
- `/upgrade-toolkit` regenerates pointers (useful when new commands are added)

### Directory Structure

Current expected structure (from `standards/project-structure.yaml`):
```
.project/
├── plans/
├── sessions/
├── reviews/
├── discoveries/
├── ideas/
├── project.yaml
└── (working files: backlog.md, discovery.md)

Note: `status.md` and `sessions/` are gitignored (ephemeral work state).

.claude/
├── commands/     (full copies from standards)
├── hooks/
└── templates/
```

Deprecated:
- `.project/checkpoints/` (replaced by `sessions/`)

### Legacy Projects

For projects created before dev-toolkit, `/upgrade-toolkit` will:
1. Create the full dev-toolkit structure
2. Copy command files from standards
3. Scan for existing markdown documents
4. Classify them as DISCOVERY/PLAN/HYBRID/OTHER
5. Suggest migration locations (interactive)

---

## Manual Migration

If you prefer manual control:

### 1. Create Missing Directories

```bash
mkdir -p .project/{plans,sessions,reviews,discoveries,ideas}
mkdir -p .claude/{commands,hooks,templates}
```

### 2. Generate Command Pointers

```bash
# Generate pointer files for all commands
for cmd in ~/dev-toolkit/standards/commands/pointers/*.md; do
  cmd_name=$(basename "$cmd")
  cmd_title=$(basename "$cmd" .md | sed 's/-/ /g; s/\b\w/\u&/g')
  cat > .claude/commands/$cmd_name << EOF
# $cmd_title

See: ~/dev-toolkit/standards/commands/pointers/$cmd_name
EOF
done
```

### 3. Update project.yaml

Ensure `schema_version` is present:
```yaml
schema_version: "1.0"
```

### 4. Remove Deprecated Directories

```bash
rmdir .project/checkpoints  # if empty
```

---

## Validation

After migration, verify:

```bash
# Check structure
tree .project/ .claude/

# Test commands work
/startup
```

---

## Getting Help

If migration is complex:
1. Create a git commit before starting (rollback point)
2. Run `/upgrade-toolkit`
3. Use `git diff` to review all changes before committing

---

**Last updated:** 2026-01-24 (single /upgrade-toolkit command)
