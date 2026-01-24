# Dev-Toolkit Alignment Audit

**Project:** dev-toolkit
**Audited:** 2026-01-20T14:14:04-07:00

---

## COMMANDS

### OUTDATED (different from standards)

All command files have diverged from their standard definitions. This appears to be intentional evolution of the toolkit itself, as this IS the dev-toolkit project.

- `startup.md` (+/- 43 lines)
- `planning.md` (+/- 390 lines, major changes)
- `backlog.md` (+/- 75 lines)
- `implement.md` (+/- 208 lines, major changes)
- `checkpoint.md` (+/- 85 lines)
- `code-review.md` (+/- 42 lines)
- `discovery.md` (+/- 241 lines, major changes)
- `generate-onboarding.md` (+/- 242 lines, major changes)
- `audit-toolkit.md` (+/- 256 lines, major changes)
- `migrate-toolkit.md` (+/- 387 lines, major changes)

**Note:** This is expected for the dev-toolkit project itself. The `.claude/commands/` directory contains working implementations that define the standards, while `standards/commands/` contains the canonical specifications.

**Action:** The divergence indicates that either:
1. `.claude/commands/` should be updated to match `standards/` (standards are authoritative), OR
2. `standards/` should be updated to match `.claude/commands/` (implementations are working versions)

---

## STRUCTURE

### LEGACY DIRECTORIES

**`.project/checkpoints/`** (contains 4 files)
- This directory uses the old naming convention
- Current standard is `.project/sessions/`
- Contains:
  - checkpoint-2026-01-14-1932.md
  - checkpoint-2026-01-15-0542.md
  - checkpoint-2026-01-17-1913.md
  - checkpoint-2026-01-18-1945.md

**Recommendation:** Move checkpoint files to `.project/sessions/` directory for consistency with current standards, or remove if superseded by newer session files.

### EXTRA FILES

**`.project/session-checkpoint.md`**
- Not part of standard structure
- Appears to be a working file or duplicate

**Recommendation:** Clarify purpose or remove if redundant with `.project/sessions/` directory.

### CURRENT STRUCTURE

✓ `.project/plans/` - Present
✓ `.project/sessions/` - Present
✓ `.project/discoveries/` - Present
✓ `.project/reviews/` - Present
✓ `.claude/commands/` - Present
✓ `.claude/hooks/` - Present
✓ `.claude/templates/` - Present

---

## CLAUDE.md

### CURRENT

✓ All commands listed (`/startup`, `/planning`, `/implement`, etc.)
✓ Command descriptions match current functionality
✓ Structure documentation clear and accurate

**No issues found** - CLAUDE.md is well-maintained and current.

---

## SCHEMA

### MISSING

**`.project/project.yaml` has no `schema_version` field**

Current standard schema version: **1.0**
Project schema version: **null** (field not present)

**Action:** Add `schema_version: "1.0"` to `.project/project.yaml`

---

## SUMMARY

- **10 commands** with content drift (expected for dev-toolkit itself)
- **1 legacy directory** (`.project/checkpoints/` with 4 files)
- **1 extra file** (`.project/session-checkpoint.md`)
- **Schema version:** MISSING (should be "1.0")

---

## ANALYSIS: Dev-Toolkit Meta-Problem

This audit reveals an interesting meta-problem: **dev-toolkit is auditing itself**.

The command file drift is expected because:
1. This project IS dev-toolkit - it defines the standards
2. `.claude/commands/` contains working implementations
3. `standards/commands/` contains canonical specifications
4. They should theoretically match, but may drift during development

**Two possible interpretations:**

**Option A: Standards are authoritative**
- `standards/commands/*.md` define the canonical behavior
- `.claude/commands/*.md` should be kept in sync
- Current drift represents unsynced local implementations

**Option B: Implementations are authoritative**
- `.claude/commands/*.md` are the working versions
- `standards/commands/*.md` should be updated to match
- Current drift represents improvements not yet documented

**Recommendation:** Establish which is source of truth and sync them.

---

## NEXT STEPS

### Immediate Actions

1. **Add schema_version to project.yaml**
   ```bash
   yq_go e -i '.schema_version = "1.0"' .project/project.yaml
   ```

2. **Decide on command file authority**
   - If standards are authoritative: Copy `standards/commands/*.md` → `.claude/commands/*.md`
   - If implementations are authoritative: Copy `.claude/commands/*.md` → `standards/commands/*.md`

3. **Clean up legacy structure**
   - Review `.project/checkpoints/` files
   - Move relevant ones to `.project/sessions/` with renamed format
   - Remove `.project/session-checkpoint.md` if redundant

### Optional Actions

- Run `/migrate-toolkit` (though it may create circular logic on dev-toolkit itself)
- Manually sync command files based on authority decision
- Document the standards vs implementation relationship in CLAUDE.md
