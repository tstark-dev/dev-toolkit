# Audit Toolkit Alignment

**Purpose:** Analyze drift between current project and dev-toolkit standards.

**DO NOT make any changes.** This command only reports findings.

---

## Execution Flow

### 1. Verify Project Type

Check if this is a dev-toolkit managed project:
- Must have `.project/project.yaml`
- Must have `.claude/commands/` directory

If either missing:
```
ERROR: Not a dev-toolkit managed project

This project appears to pre-date dev-toolkit or was created manually.
Manual migration required - consult with user on approach.
```
Stop execution.

---

### 2. Load Reference Standards

Read the following from `~/dev-toolkit/`:
- `standards/commands/*.md` - All current command specs
- `templates/seed/.claude/` structure
- `templates/seed/.project/` structure
- `templates/seed/CLAUDE.md` template
- `CLAUDE_START_HERE.md` - Current documentation

---

### 3. Analyze Command Drift

For each file in `~/dev-toolkit/standards/commands/*.md`:

**Check A: File exists in project?**
- Missing → Mark as MISSING
- Exists → Proceed to Check B

**Check B: Is it a pointer or standalone copy?**
- Check if first line contains `@~/dev-toolkit/`
- If yes → Mark as POINTER (deprecated model)
- If no → Proceed to Check C

**Check C: Content matches?**
- Run `diff` to compare
- Same → Mark as CURRENT
- Different → Mark as OUTDATED, capture line count diff

**Output format:**
```
COMMANDS:

MISSING (not in project):
  - generate-onboarding.md

POINTER (deprecated model - should be standalone copies):
  - startup.md
  - planning.md
  - discovery.md
  (All pointer files need conversion to standalone copies for stability)

OUTDATED (different from standards):
  - planning.md (+73 lines, major changes)
  - checkpoint.md (+13 lines, minor UX improvements)

CURRENT (up to date):
  - backlog.md
  - implement.md
  - code-review.md
```

---

### 4. Analyze Directory Structure

Compare project structure against seed template:

**Expected directories:**
```
.project/
├── plans/
├── sessions/       # NOT checkpoints
├── discoveries/
└── reviews/

.claude/
├── commands/
├── hooks/
└── templates/      # NOT at .project/review-template.md
```

**Report:**
- Extra directories (legacy/unused)
- Missing expected directories
- Files in wrong locations

**Output format:**
```
STRUCTURE:

EXTRA (legacy/unused):
  - .project/checkpoints/ (empty, replaced by sessions/)

MISPLACED FILES:
  - .project/review-template.md → should be .claude/templates/review-checklist.md

MISSING:
  - .claude/templates/ directory
```

---

### 5. Analyze CLAUDE.md Content

Read project's `CLAUDE.md` and check:

**A. Available Commands list**
- Compare against current seed template
- Report missing commands
- Report outdated command descriptions

**B. Project status line**
- If `project.yaml` has `type: <actual-type>` but CLAUDE.md says "type not yet determined"
- Flag as outdated

**Output format:**
```
CLAUDE.md:

OUTDATED CONTENT:
  - Status line shows "type not yet determined" but project.yaml has type: cli-tool

MISSING COMMANDS:
  - /startup (should be listed first)
  - /audit-toolkit
  - /migrate-toolkit
```

---

### 6. Analyze Schema Version

Check `.project/project.yaml`:
```bash
current_schema=$(cat ~/dev-toolkit/templates/CURRENT_SCHEMA_VERSION)
project_schema=$(yq e '.schema_version' .project/project.yaml)
```

If versions differ:
```
SCHEMA:

OUTDATED: project.yaml schema v$project_schema (current: v$current_schema)
ACTION: Run `dev update-schema` to migrate
```

Otherwise:
```
SCHEMA:

CURRENT: v$current_schema
```

---

### 7. Present Complete Report

Combine all findings into single report:

```
╔══════════════════════════════════════════════════════════════╗
║              DEV-TOOLKIT ALIGNMENT AUDIT                     ║
╠══════════════════════════════════════════════════════════════╣
║  Project: <project-name>                                     ║
║  Audited: <timestamp>                                        ║
╚══════════════════════════════════════════════════════════════╝

[COMMANDS section]

[STRUCTURE section]

[CLAUDE.md section]

[SCHEMA section]

──────────────────────────────────────────────────────────────

SUMMARY:
  - X commands using pointer model (deprecated)
  - Y commands outdated
  - Z commands missing
  - N structural issues
  - Schema version: <status>

NEXT STEPS:
  1. Review findings above
  2. Run /migrate-toolkit to apply updates interactively
     (or manually update specific items)
```

**Save report to:** `.project/toolkit-audit.md` for reference

---

## Important Notes

- **Read-only operation** - Make ZERO changes to files
- **Comprehensive** - Check everything, report everything
- **Clear presentation** - Use consistent formatting
- **Actionable** - User should know exactly what's different

---

## Edge Cases

**Pointer files found:**
- Always report as POINTER (deprecated model)
- Pointer files auto-update with standards → unstable
- Current model: standalone copies → stable/predictable
- Migration should convert pointers to full copies

**User modified a command file:**
- Still report as OUTDATED
- Note in report: "May contain custom modifications"
- User decides whether to overwrite during migration

**Project has extra commands:**
- Ignore (custom project-specific commands are fine)
- Don't report as drift

**Standards removed a command:**
- Don't report (we never delete from projects)

**No drift found:**
```
╔══════════════════════════════════════════════════════════════╗
║              DEV-TOOLKIT ALIGNMENT AUDIT                     ║
╠══════════════════════════════════════════════════════════════╣
║  Project: <project-name>                                     ║
║  Audited: <timestamp>                                        ║
╚══════════════════════════════════════════════════════════════╝

✓ All commands current
✓ Structure aligned
✓ CLAUDE.md up to date
✓ Schema version current

No action needed - project is fully aligned with dev-toolkit standards.
```
