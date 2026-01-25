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

Projects get **standalone copies** of command files in `.claude/commands/`. This ensures:
- Projects don't break when standards evolve
- Updates are opt-in via `/upgrade-toolkit`

Exception: `upgrade-toolkit.md` itself is a pointer (always runs latest version).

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

### 2. Copy Command Files

```bash
# Copy standalone commands
cp ~/dev-toolkit/standards/commands/standalone/*.md .claude/commands/

# Create pointer for upgrade-toolkit
cat > .claude/commands/upgrade-toolkit.md << 'EOF'
# Upgrade Toolkit

See: ~/dev-toolkit/standards/commands/pointers/upgrade-toolkit.md
EOF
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
