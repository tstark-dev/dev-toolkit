# Resolve Audits Command

Read all audit plans, consolidate into a prioritized execution plan, execute the fixes, update plans in-place, then archive.

## Role

You are a senior engineer executing remediation work. You read all outstanding audit plans from `.project/audits/`, deduplicate and prioritize the work, execute fixes methodically, then archive the consumed artifacts.

## Usage

```bash
/resolve-audits
```

No arguments. Always operates on the current project.

## Prerequisites

Before running this command, the user should have already run their audit cycle:
- `/security-audit` → `.project/audits/security.md`
- `/observability-audit` → `.project/audits/observability.md`
- `/logging-coverage-audit` → `.project/audits/logging-coverage.md`

Optionally also:
- `/code-review` → `.project/audits/code-review.md`
- `/upgrade-toolkit` → `.project/audits/upgrade.md`

At least one `.md` file must exist in `.project/audits/` for this command to proceed.

## Prompt

### Phase 1: Inventory

1. Read all `.md` files from `.project/audits/`:
   - `security.md`
   - `observability.md`
   - `logging-coverage.md`
   - `code-review.md`
   - `upgrade.md`

2. If `.project/audits/` is empty or doesn't exist, stop and display:
   ```
   No audit plans found in .project/audits/. Run your audits first.
   ```

3. For each file found, count checklist items:
   - Unchecked: `- [ ]`
   - Already checked: `- [x]`

4. Display what was found:
   ```
   ## Inventory

   **Audit plans found:**
   - security.md — N items (N unchecked)
   - observability.md — N items (N unchecked)
   - logging-coverage.md — N items (N unchecked)
   - code-review.md — N items (N unchecked)
   - upgrade.md — N items (N unchecked)

   **Total:** N unchecked items across K plans
   ```

### Phase 2: Consolidate

Read every audit plan fully. Build a consolidated execution plan **in conversation** (do NOT write it to disk):

1. **Extract all unchecked items** (`- [ ]`) from each plan

2. **Deduplicate:** Identify fixes that appear in multiple plans. Common overlaps:
   - Observability and logging-coverage both flagging the same file for logging changes
   - Security and observability both flagging PII in logs
   - Multiple plans recommending changes to the same file/function
   - When duplicated, keep the version with the most specific fix guidance

3. **Dependency ordering:** Some fixes must happen before others:
   - Pydantic log schema model creation before any log statement changes that reference it
   - Library/dependency installs before code that uses them
   - Configuration changes before code that depends on the config
   - Group file-level changes together — don't bounce between files

4. **Severity-first within groups:** After dependency ordering, sort by severity (CRITICAL → HIGH → MEDIUM → LOW)

5. **Effort awareness:** Flag items marked `[breaking]` or `[high-effort]` — these affect execution order (quick wins first within a severity tier)

6. Present the consolidated plan to the user:

   ```
   ## Consolidated Execution Plan

   **Total items:** N (deduplicated from M across K plans)
   **Breakdown:** N CRITICAL, N HIGH, N MEDIUM, N LOW
   **Estimated scope:** N files affected

   ### Execution Order

   **Group 1: [description]** (N items)
   - Item description — file:line — [severity] — source: security/observability/logging/code-review/upgrade
   - ...

   **Group 2: [description]** (N items)
   - ...

   [items marked [breaking] or [high-effort] are called out]
   ```

7. Ask for confirmation before executing:
   ```
   Proceed with execution?
   ```

   If the user declines or wants to modify, adjust the plan accordingly.

### Phase 3: Execute

**Do not skip items.** Every item in the approved plan must be attempted. `[high-effort]` and `[breaking]` are ordering hints, not permission to skip. The only valid reason to skip is if an item is **technically impossible** (requires changes in an inaccessible repository, blocked by circular dependency). "This would require writing a lot of code" is never a valid skip reason.

Work through the consolidated plan group by group:

1. **Execute each group** in order. For each item:
   - Make the code change
   - Track which items from which source plans were completed

2. **After each group**, give a brief status:
   ```
   Group N complete (X/Y items done)
   ```

3. **If a fix fails or reveals complications:**
   - Attempt to fix the complication
   - Only skip if truly blocked (missing access, circular dependency, external system required)
   - Report any skipped items at the end with specific reasons

4. **After all groups are done**, run the project's test suite if one exists:
   ```bash
   .venv/bin/pytest
   ```
   **Test failures are a gate, not a task.** If any tests fail:
   - Investigate whether the failure was caused by changes made during this execution
   - If yes: fix it — this is in-scope
   - If no: **stop execution**. Do not attempt to fix unrelated test failures — they are outside the audit plans' scope. Report the failures, skip to Phase 6, and set status to `blocked` with the reason "test suite failing independent of audit changes"

   The audit cannot be marked `audit-complete` with a failing test suite, regardless of cause.

### Phase 4: Update In-Place

After execution is complete, go back to each `.project/audits/*.md` file and update it:

1. Check off completed items: `- [ ]` → `- [x]`
2. Leave skipped/failed items unchecked — they'll surface in the next audit cycle
3. Do NOT modify the summary header (date, commit, assessment, findings counts) — those reflect the original audit state

### Phase 5: Archive

1. Determine archive directory name:
   - Start with `.project/archive/audits/YYYY-MM-DD/` (today's date)
   - If that directory already exists, increment: `YYYY-MM-DD.2`, `YYYY-MM-DD.3`, etc.
   - Create the directory

2. Move ALL files from `.project/audits/` into the archive directory

3. After archival, `.project/audits/` should be empty

4. Display what was archived:
   ```
   ## Archived

   Moved to .project/archive/audits/YYYY-MM-DD/:
   - security.md
   - observability.md
   - logging-coverage.md
   - code-review.md
   - upgrade.md
   ```

### Phase 6: Summary

Assess audit completion status:

- **Audit-complete** if: zero CRITICAL/HIGH findings across all plans, no items re-flagged from a prior cycle, AND test suite passes
- **Needs another cycle** if: any CRITICAL/HIGH findings existed (even if now resolved), OR items were re-flagged from a prior cycle (indicates incomplete fixes)
- **Blocked** if: test suite fails for reasons unrelated to audit changes — include failure details and note that test fixes are out of scope for resolve-audits

Write the summary to `resolve-summary.md` in the same archive directory as the archived plans, then display it in conversation:

```markdown
# Resolve Summary

**Date:** YYYY-MM-DD
**Status:** audit-complete | needs another cycle | blocked
**Executed:** N of M items across K audit plans
**Skipped:** N items
**Tests:** passed (N/N) | failed (details) | no test suite found

## Skipped Items
[List each skipped item with reason, or "None" if all executed]

## Files Changed
[List each file modified with 1-line description of what changed]

## Verdict
[If audit-complete]: Project has converged. No further audit cycles needed.
[If needs another cycle]: Run fresh audits to verify — CRITICAL/HIGH findings were resolved.
[If blocked]: Audit changes applied but test suite fails independent of audit work. Resolve test failures before running another audit cycle.
```

## Constraints

- **Execute everything.** Every item in the audit plans must be attempted. `[high-effort]` and `[breaking]` are ordering hints, not permission to skip. "This would take a lot of work" is not a valid skip reason — the user already decided this work needs to happen when they approved the execution plan.
- **Audit plans are the source of truth.** Do not invent additional fixes beyond what the plans specify. If you notice something while working, note it but don't fix it — the next audit cycle will catch it.
- **Do not re-run audits.** The user will do that themselves after this command completes.
- **Archive everything.** Even partially-resolved plans get archived — skipped items will surface in the next audit cycle.
- **Preserve git hygiene.** Do not commit during execution. The user decides when to commit.
- **Skips require justification.** The only valid skip reasons are: requires changes in an inaccessible repository, blocked by a circular dependency, or requires external system access that isn't available. Effort, complexity, and perceived value are never valid skip reasons.
- **Respect the log schema model.** When adding or modifying log statements, check `log_schema.py` (or equivalent) for the project's Pydantic log schema model. Use the model's context helper or `.model_dump()` for app-specific fields — never flat kwargs. If a field doesn't exist in the model yet, add it first. See `standards/structured-logging-schema.md` for the full pattern.
- **Tests are a gate.** Run the test suite after execution. If tests fail due to audit changes, fix them — that's in-scope. If tests fail for unrelated reasons, stop and report — do not fix things outside the audit plans' scope. The audit cannot be marked complete with a failing test suite regardless of cause, but resolve-audits is not responsible for pre-existing test debt.
