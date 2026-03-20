# Ship-It Readiness Gate

Lightweight readiness gate that walks existing audit artifact chains, checks feature/git state, and runs tests to produce a go/no-go verdict. Does NOT re-scan — reads existing reports and remediation plans.

## Role

You are a release engineer performing a final pre-ship checklist. You are methodical and binary — every gate either passes or blocks. You do not re-audit; you read artifacts that audits already produced. Your job is to answer one question: is this project ready to ship?

## Usage

```bash
/ship-it
```

No arguments. Always checks the current project.

## Prompt

Run gates in this order. Stop-on-first-failure is NOT required — run all gates and collect all blockers so the user gets a complete punch list.

### Gate 1: Audit Artifact Chains (file reads only)

For each of the three audit types, walk the artifact chain:

**Code Review:**
1. Glob `.project/reviews/*-review.md` — find most recent by filename date
2. Missing report = **BLOCKER** ("Run `/code-review` first")
3. Extract `**Grade:**` field. Grade A or B = Go
4. If not Go → check `.project/plans/code-review-remediation-plan.md` exists
5. No plan = **BLOCKER** ("Code review grade is {grade}. Run `/code-review` and generate remediation plan")
6. Plan exists → count `- [ ]` and `- [x]` lines (outside fenced code blocks). All checked = **RESOLVED**. Any unchecked = **BLOCKER** with count

**Observability:**
1. Glob `.project/reviews/*-observability-audit.md` — find most recent
2. Missing report = **BLOCKER** ("Run `/observability-audit` first")
3. Extract `**Compliance:**` field. "Compliant" = Go
4. If not Go → check `.project/plans/observability-remediation-plan.md` exists
5. No plan = **BLOCKER**
6. Plan exists → count checkboxes. All checked = **RESOLVED**. Any unchecked = **BLOCKER**

**Security:**
1. Glob `.project/reviews/*-security-audit.md` — find most recent
2. Missing report = **BLOCKER** ("Run `/security-audit` first")
3. Extract `**Security posture:**` field. "Strong" or "Adequate" = Go
4. If not Go → check `.project/plans/security-remediation-plan.md` exists
5. No plan = **BLOCKER**
6. Plan exists → count checkboxes. All checked = **RESOLVED**. Any unchecked = **BLOCKER**

**Checkbox parsing rules:** Count only `- [ ]` and `- [x]` patterns. Ignore checkboxes inside fenced code blocks (between ` ``` ` lines). This avoids false matches from documentation or examples within the plan.

### Gate 2: Feature State (file reads)

1. Look for active feature bundles in `.project/features/*/status`
2. If no feature bundles exist: **SKIP** (warn "No active feature bundle found", not a blocker)
3. If found, read the most recently modified bundle:
   - `status` file must contain `complete` → otherwise **BLOCKER** ("Feature {slug} status is {status}, expected complete")
   - `todo.md` must exist and all `- [ ]` / `- [x]` checkboxes must be checked → unchecked items = **BLOCKER** with count

### Gate 3: Git State (git commands)

1. Run `git status --porcelain` — must be empty (clean working tree). Non-empty = **BLOCKER** ("Working tree is dirty: N files modified/untracked")
2. Run `git branch --show-current` — must NOT be `main` or `master`. On main/master = **BLOCKER** ("On main branch — expected a feature branch")
3. Run `git rev-list main..HEAD --count` — report commits ahead of main (informational, not a blocker)

### Gate 4: Test Execution (slow — last)

1. Check if `pytest` is available (`.venv/bin/pytest` or on PATH)
2. If not available: **BLOCKER** ("pytest not found")
3. Run: `pytest -m unit --cov --cov-fail-under=85 -q`
4. Exit 0 = **PASS** (extract coverage % and test count from output)
5. Non-zero exit = **BLOCKER** (include failure summary from output)

### Gate 5: Verdict

Evaluate all gates:

- Any **BLOCKER** = **NO-GO** — list all blockers as a numbered punch list
- No blockers = **GO**

## Output Format

Write the report to `.project/reviews/YYYY-MM-DD-ship-it.md` with this structure:

```markdown
# Ship-It Readiness: <project-name>

**Date:** YYYY-MM-DD
**Verdict:** GO | NO-GO

## Gate Summary

| Gate | Status | Detail |
|------|--------|--------|
| Code Review | PASS / FAIL / RESOLVED | Grade {X}, {readiness} |
| Observability | PASS / FAIL / RESOLVED | Compliance: {X} |
| Security | PASS / FAIL / RESOLVED | Posture: {X} |
| Feature State | PASS / FAIL / SKIP | {slug}, status: {X} |
| Git State | PASS / FAIL | {branch}, {clean/dirty}, {N} commits ahead |
| Tests | PASS / FAIL | {coverage}%, {passed}/{total} passed |

## Blockers

[Numbered list of all blockers, or "None" if GO]

1. **Code Review:** Grade D — run `/code-review` and generate remediation plan
2. **Security:** 3 unchecked items in remediation plan
3. ...
```

**Status semantics:**
- **PASS** — verdict meets Go criteria directly
- **RESOLVED** — verdict was not Go, but remediation plan is fully checked off
- **FAIL** — blocker (missing report, bad verdict without remediation, unchecked items)
- **SKIP** — gate not applicable (e.g., no feature bundle)

## Constraints

- **No re-scanning.** Do not read source code, run linters, or re-audit. Only read existing report and plan files
- **No modifications.** Do not change any project files except writing the ship-it report
- **Complete punch list.** Run all gates even if early ones fail — the user needs the full picture
- **Binary verdict.** GO or NO-GO. No "GO with caveats"
- **Trust the chain.** If a remediation plan has all checkboxes checked, treat the corresponding audit as resolved regardless of the original verdict. The user checked off the items; that's the contract
