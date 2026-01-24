# Migrating Projects to Current Standards

**Purpose:** Guide for updating existing projects to match current dev-toolkit standards.

---

## Automated Migration (Recommended)

Dev-toolkit now provides automated tools for migration:

### Step 1: Run Audit

```bash
/audit-toolkit
```

This analyzes your project and generates a report at `.project/toolkit-audit.md` showing:
- Missing or outdated command files
- Directory structure issues
- Schema version status
- For legacy projects: classification of existing documents

### Step 2: Run Migration

```bash
/migrate-toolkit
```

This interactively applies fixes based on the audit:
- Creates missing directories
- Copies missing command files from standards
- Updates outdated command files
- Converts legacy documents to proper locations
- Updates schema version

Every change requires your approval - nothing is automatic.

---

## What Gets Migrated

### Command Model

Projects get **standalone copies** of command files in `.claude/commands/`. This ensures:
- Projects don't break when standards evolve
- Updates are opt-in via `/migrate-toolkit`
- Custom modifications are detected and preserved

If your project has old pointer files (3-line files with `See: path`), `/migrate-toolkit` will convert them to full copies.

### Directory Structure

Current expected structure (from `standards/project-structure.yaml`):
```
.project/
├── plans/
├── sessions/
├── reviews/
├── discoveries/
├── project.yaml
└── (working files: status.md, backlog.md, discovery.md)

.claude/
├── commands/     (full copies from standards)
├── hooks/
└── templates/
```

Deprecated:
- `.project/checkpoints/` (replaced by `sessions/`)

### Legacy Projects

For projects created before dev-toolkit, `/audit-toolkit` will:
1. Scan for existing markdown documents
2. Classify them as DISCOVERY/PLAN/HYBRID/OTHER
3. Suggest migration paths

Then `/migrate-toolkit` can:
1. Create the full dev-toolkit structure
2. Move documents to appropriate locations
3. Copy command files from standards

---

## Manual Migration

If you prefer manual control or need to understand the changes:

### 1. Create Missing Directories

```bash
mkdir -p .project/{plans,sessions,reviews,discoveries}
mkdir -p .claude/{commands,hooks,templates}
```

### 2. Copy Command Files

```bash
cp ~/dev-toolkit/standards/commands/*.md .claude/commands/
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
/audit-toolkit  # Should show no drift
```

---

## Getting Help

If migration is complex:
1. Create a git commit before starting (rollback point)
2. Run `/audit-toolkit` to see full analysis
3. Run `/migrate-toolkit` for guided migration
4. Use `git diff` to review all changes before committing

---

**Last updated:** 2026-01-24 (standalone copy model, automated migration)
