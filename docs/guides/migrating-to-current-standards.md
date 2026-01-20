# Migrating Projects to Current Standards

**Purpose:** Guide for updating existing projects to match current dev-toolkit command standards and infrastructure expectations.

**When to use:** When dev-toolkit's `standards/commands/*.md` have been updated and you need to bring an existing project up to date.

---

## Overview

Dev-toolkit uses a **copy-at-init** architecture. Projects get command copies at initialization and remain frozen at that version. This prevents toolkit updates from breaking existing projects, but means older projects need manual migration to get new features.

**Migration is a 4-step process:**
1. Read current dev-toolkit standards
2. Evaluate standards against project infrastructure
3. Plan migration (identify gaps and solutions)
4. Execute migration

---

## Step 1: Read Current Standards

### Commands to Review

Read all command files from dev-toolkit standards:

```bash
ls ~/dev-toolkit/standards/commands/
```

Current commands (as of schema v1.0):
- `checkpoint.md`
- `discovery.md`
- `fetch-backlog.md`
- `implement.md`
- `planning.md`
- `startup.md`

### What to Look For

For each command, identify:
- **Directory expectations** - What `.project/` subdirectories does it need?
- **File expectations** - What files does it create/read/modify?
- **Workflow patterns** - Does it reference other files (status.md, backlog.md, etc.)?
- **Tool usage** - Any new tools or patterns?

**Example:** If `implement.md` says "read `.project/status.md`", the project needs that file structure.

---

## Step 2: Evaluate Project Infrastructure

### Current Project Structure Check

Examine the project's `.project/` directory:

```bash
cd <project-directory>
tree .project/
```

**Standard structure (schema v1.0):**
```
.project/
├── project.yaml          # Project metadata
├── plans/                # Implementation plans
├── sessions/             # Session archives
│   └── latest-summary.md # Pointer to latest session
├── checkpoints/          # Session checkpoints
├── discovery.md          # Discovery output (if exists)
├── status.md             # Current work (created by /fetch-backlog)
└── backlog.md            # Remaining work (created by /planning)
```

### Gap Analysis

Compare project structure against standard expectations:

**Common gaps:**
- Missing `checkpoints/` directory
- Missing `sessions/` directory
- Old session tracking files (e.g., `session.yaml` instead of `status.md`)
- Commands reference old file patterns
- Missing schema_version in `project.yaml`

### LLM Prompt for Analysis

```
Read the following command standards from ~/dev-toolkit/standards/commands/:
- [list commands]

Now examine this project's .project/ directory structure.

Identify:
1. Missing directories required by standards
2. Files in old format that need migration
3. Workflow mismatches (e.g., uses session.yaml but standards expect status.md)
4. Any breaking changes between old commands and new standards

Present a migration plan with specific actions needed.
```

---

## Step 3: Plan Migration

### Migration Checklist Template

**Infrastructure Changes:**
- [ ] Create missing directories
- [ ] Migrate old files to new format
- [ ] Update project.yaml schema_version (if needed)
- [ ] Remove obsolete files

**Command Updates:**
- [ ] Update checkpoint.md
- [ ] Update discovery.md
- [ ] Update fetch-backlog.md
- [ ] Update implement.md
- [ ] Update planning.md
- [ ] Update startup.md

**Validation:**
- [ ] Test /startup works
- [ ] Test /checkpoint works
- [ ] Verify .project/ structure matches standards

### Common Migration Scenarios

#### Scenario 1: Project Missing Checkpoints Directory

**Gap:** Standards expect `.project/checkpoints/` but project only has `.project/sessions/`

**Solution:**
```bash
mkdir -p .project/checkpoints
```

**Note:** Old session archives in `.project/sessions/` can stay (backwards compatible).

---

#### Scenario 2: Project Uses session.yaml Instead of status.md

**Gap:** Old workflow used `.project/session.yaml` to track current work. New standards use `.project/status.md`.

**Solution:**
1. Review existing `session.yaml` to understand current state
2. Create `status.md` with current work (if applicable)
3. Keep `session.yaml` for historical reference (don't delete)
4. Update commands to use `status.md` going forward

**Example status.md format:**
```markdown
# Current Work

**Block:** [Current focus area]
**Started:** [Timestamp]

## Active Tasks
- [ ] Task 1
- [ ] Task 2

## Completed Today
- [x] Task that's done
```

---

#### Scenario 3: Commands Have Different File References

**Gap:** Old `implement.md` references `requested_permissions.md`, new one doesn't.

**Solution:**
1. Determine if old file is still needed
2. If yes: Keep file, note in project docs
3. If no: Safe to delete after migration
4. Update command to new standard

**Safe deletion rule:** Only delete if file is empty or contains only template/placeholder content.

---

#### Scenario 4: Missing schema_version in project.yaml

**Gap:** Old projects don't have `schema_version` field.

**Solution:**
Add to top of `project.yaml`:
```yaml
schema_version: "1.0"
```

---

## Step 4: Execute Migration

### Execution Order

**Important:** Do infrastructure changes BEFORE command updates.

**Correct order:**
1. Create missing directories
2. Migrate/create required files
3. Update project.yaml
4. Update command files
5. Validate

**Why:** Commands might fail if they expect directories/files that don't exist yet.

### Safe Execution Pattern

For each change:
1. Make backup if modifying existing files
2. Execute change
3. Verify success
4. Move to next change

**Example:**
```bash
# Backup before modifying
cp .project/project.yaml .project/project.yaml.backup

# Make change
# ... edit project.yaml ...

# Verify
cat .project/project.yaml | grep schema_version
```

### Command File Updates

**Pattern for updating commands:**

```bash
# For each command:
# 1. Read the standard version
cat ~/dev-toolkit/standards/commands/checkpoint.md

# 2. Use Write tool to copy to project
# (Claude will use Write tool with full content)

# 3. Verify
diff .claude/commands/checkpoint.md ~/dev-toolkit/standards/commands/checkpoint.md
```

**Do NOT use references** - projects get full copies, not `See: ../../standards/...`.

---

## Step 5: Validation

### Post-Migration Checks

**Test slash commands:**
```bash
# In the migrated project:
/startup    # Should load successfully
/checkpoint # Should create checkpoint in .project/checkpoints/
```

**Verify structure:**
```bash
tree .project/
# Should match standard structure
```

**Check project.yaml:**
```bash
cat .project/project.yaml | head -5
# Should show schema_version
```

### Common Post-Migration Issues

**Issue:** `/startup` can't find latest session

**Solution:** Check `.project/sessions/latest-summary.md` exists and points to valid file

---

**Issue:** Commands reference files that don't exist

**Solution:** Review command expectations, create missing files

---

**Issue:** Checkpoint creates files in wrong location

**Solution:** Verify `.project/checkpoints/` directory exists

---

## Reference: Standard File Purposes

| File/Directory | Purpose | Created By | Used By |
|----------------|---------|------------|---------|
| `.project/project.yaml` | Project metadata | `dev init` | All commands |
| `.project/plans/` | Implementation plans | `/planning` | `/implement` |
| `.project/sessions/` | Session archives | `/checkpoint` | `/startup` |
| `.project/checkpoints/` | Session checkpoints | `/checkpoint` | `/startup` |
| `.project/discovery.md` | Discovery output | `/discovery` | `/planning` |
| `.project/status.md` | Current work tracker | `/fetch-backlog` | `/implement` |
| `.project/backlog.md` | Remaining work queue | `/planning` | `/fetch-backlog` |

---

## Tips

### When to Migrate

**Migrate when:**
- You're actively working on the project
- New standards add features you need
- Project workflow feels outdated

**Don't migrate when:**
- Project is archived/dormant
- Old commands work fine for your needs
- Migration risk > benefit

### Incremental Migration

You don't have to migrate everything at once:
- Start with critical commands (startup, checkpoint)
- Add others as needed
- Test after each change

### Preservation Strategy

**Keep these during migration:**
- Old session archives (`.project/sessions/*.md`)
- Historical tracking files (old `session.yaml`)
- Project-specific customizations

**Safe to replace:**
- Command files in `.claude/commands/`
- Template/placeholder files

---

## Example Migration Session

**Project:** email-mcp (old schema, missing checkpoints directory)

**Analysis:**
```
Current structure:
.project/
├── project.yaml (no schema_version)
├── plans/
└── sessions/

Missing:
- checkpoints/ directory
- schema_version field
- Updated commands
```

**Migration plan:**
1. Add schema_version to project.yaml
2. Create checkpoints/ directory
3. Update all 6 command files
4. Test /startup and /checkpoint

**Execution:**
```bash
# 1. Update project.yaml
# (Add schema_version: "1.0" at top)

# 2. Create directory
mkdir -p .project/checkpoints

# 3. Update commands
# (Read each from ~/dev-toolkit/standards/commands/)
# (Write to .claude/commands/)

# 4. Validate
/startup
/checkpoint
```

**Result:** Project now matches current standards, ready for modern workflow.

---

## Getting Help

If migration seems complex or risky:
1. Create a git commit before starting (rollback point)
2. Ask Claude to analyze and create migration plan
3. Review plan before executing
4. Test each step

**LLM prompt for help:**
```
I need to migrate this project to current dev-toolkit standards.

Current project structure:
[paste tree .project/]

Current project.yaml:
[paste file]

Current commands:
[list .claude/commands/]

Please analyze what needs to change and create a step-by-step migration plan.
```

---

**Last updated:** 2026-01-17 (dev-toolkit schema v1.0)
