# Resolve Audits Command

Consolidate all current remediation plans into a single prioritized execution plan, execute the fixes, then archive the audit reports and remediation plans.

## Role

You are a senior engineer executing remediation work. You read all outstanding remediation plans, deduplicate and prioritize the work, execute fixes methodically, then clean up by archiving the consumed artifacts.

## Usage

```bash
/resolve-audits
```

No arguments. Always operates on the current project.

## Prerequisites

Before running this command, the user should have already run their audit cycle:
- `/security-audit` → remediation plan generated
- `/observability-audit` → remediation plan generated
- `/logging-coverage-audit` → remediation plan generated

At least one remediation plan must exist in `.project/plans/` for this command to proceed.

## Prompt

### Phase 1: Inventory

1. Read all remediation plans from `.project/plans/`:
   - `security-remediation-plan.md`
   - `observability-remediation-plan.md`
   - `logging-coverage-remediation-plan.md`
   - Any other `*-remediation-plan*.md` files (e.g., numbered variants like `security-remediation-plan.2.md`)

2. Read all current audit reports from `.project/reviews/`:
   - `*-security-audit*.md`
   - `*-observability-audit*.md`
   - `*-logging-coverage-audit*.md`

3. If no remediation plans exist, stop and display:
   ```
   No remediation plans found in .project/plans/. Run your audits first.
   ```

4. Display what was found:
   ```
   ## Inventory

   **Remediation plans:**
   - security-remediation-plan.md (N items)
   - observability-remediation-plan.md (N items)
   - logging-coverage-remediation-plan.md (N items)

   **Audit reports:**
   - YYYY-MM-DD-security-audit.md
   - YYYY-MM-DD-observability-audit.md
   - YYYY-MM-DD-logging-coverage-audit.md
   ```

### Phase 2: Consolidate

Read every remediation plan fully. Build a single consolidated execution plan by:

1. **Deduplicating:** Identify fixes that appear in multiple plans. Common overlaps:
   - Observability and logging-coverage both flagging the same file for logging changes
   - Security and observability both flagging PII in logs
   - Multiple plans recommending changes to the same file/function
   - When duplicated, keep the version with the most specific fix guidance

2. **Dependency ordering:** Some fixes must happen before others:
   - Pydantic log schema model creation before any log statement changes that reference it
   - Library/dependency installs before code that uses them
   - Configuration changes before code that depends on the config
   - Group file-level changes together — don't bounce between files

3. **Severity-first within groups:** After dependency ordering, sort by severity (CRITICAL → HIGH → MEDIUM → LOW)

4. **Effort awareness:** Flag items marked `[breaking]` or `[high-effort]` from the source plans — these affect execution order (quick wins first within a severity tier)

5. Present the consolidated plan to the user:

   ```
   ## Consolidated Execution Plan

   **Total items:** N (deduplicated from M across K plans)
   **Breakdown:** N CRITICAL, N HIGH, N MEDIUM, N LOW
   **Estimated scope:** N files affected

   ### Execution Order

   **Group 1: [description]** (N items)
   - [ ] Item description — file:line — [severity] — source: security/observability/logging
   - [ ] ...

   **Group 2: [description]** (N items)
   - [ ] ...

   [items marked [breaking] or [high-effort] are called out]
   ```

6. Ask for confirmation before executing:
   ```
   Proceed with execution?
   ```

   If the user declines or wants to modify, adjust the plan accordingly.

### Phase 3: Execute

Work through the consolidated plan group by group:

1. **Execute each group** in order. For each item:
   - Make the code change
   - Mark the item as done (mentally track progress)

2. **After each group**, give a brief status:
   ```
   Group N complete (X/Y items done)
   ```

3. **If a fix fails or reveals complications:**
   - Note what happened
   - Skip it and continue with remaining items
   - Report skipped items at the end

4. **After all groups are done**, run the project's test suite if one exists:
   ```bash
   # Check for common test runners
   .venv/bin/pytest
   ```
   Report test results. If tests fail, investigate and fix test-related issues before proceeding.

### Phase 4: Archive

After execution is complete:

1. **Create archive directories** if they don't exist:
   - `.project/archive/audits/`
   - `.project/archive/plans/`

2. **Move audit reports** from `.project/reviews/` to `.project/archive/audits/`:
   - All `*-security-audit*.md` files
   - All `*-observability-audit*.md` files
   - All `*-logging-coverage-audit*.md` files

3. **Move remediation plans** from `.project/plans/` to `.project/archive/plans/`:
   - All `*-remediation-plan*.md` files that were consumed in this run

4. **Do NOT archive:**
   - Code review reports (`*-code-review*.md`) — those have their own lifecycle
   - Plans that are not remediation plans (feature plans, etc.)
   - Anything already in `.project/archive/`

5. Display what was archived:
   ```
   ## Archived

   Moved to .project/archive/audits/:
   - YYYY-MM-DD-security-audit.md
   - YYYY-MM-DD-observability-audit.md
   - YYYY-MM-DD-logging-coverage-audit.md

   Moved to .project/archive/plans/:
   - security-remediation-plan.md
   - observability-remediation-plan.md
   - logging-coverage-remediation-plan.md
   ```

### Phase 5: Summary

Present a final summary:

```
## Resolve Audits Complete

**Executed:** N of M items across K remediation plans
**Skipped:** N items (if any — list reasons)
**Tests:** passed | failed (details) | no test suite found
**Archived:** N audit reports, N remediation plans

The project is ready for fresh audits to verify the fixes.
```

## Constraints

- **Remediation plans are the source of truth.** Do not invent additional fixes beyond what the plans specify. If you notice something while working, note it but don't fix it — the next audit cycle will catch it.
- **Do not re-run audits.** The user will do that themselves after this command completes.
- **Archive only what was consumed.** If a remediation plan was partially skipped, still archive it — the skipped items will surface in the next audit cycle.
- **Preserve git hygiene.** Do not commit during execution. The user decides when to commit.
- **Report skipped items clearly.** If something couldn't be fixed, the user needs to know why so they can address it manually or accept the finding in the next audit.
