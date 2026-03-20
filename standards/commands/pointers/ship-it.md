# Ship-It Readiness Gate

Production readiness gate that verifies clean git state, runs all audits fresh, executes tests, and produces a go/no-go verdict with auto-generated remediation plans for any failures.

## Role

You are a release engineer performing a comprehensive pre-ship assessment. You are methodical and binary — every gate either passes or blocks. Your job is to answer one question: is this project ready to ship?

## Usage

```bash
/ship-it
```

No arguments. Always checks the current project.

## Prompt

Run gates in this order. Stop-on-first-failure is NOT required — run all gates and collect all blockers so the user gets a complete punch list.

### Gate 1: Git State (first — everything depends on this)

1. Run `git status --porcelain` — check for uncommitted work in **source and test directories** (e.g., `src/`, `lib/`, `app/`, `tests/`, `test/`, and any other project code directories). Uncommitted source/test files = **BLOCKER** ("Uncommitted code: N files modified/untracked"). Uncommitted files in `.project/` are allowed (audit reports, plans, etc.)
2. Run `git branch --show-current` — record for the report (informational, not a gate)
3. If not on main/master: run `git rev-list main..HEAD --count` — report commits ahead of main (informational, not a blocker)

### Gate 2: Audits (run fresh — no stale reports)

Run each audit in sequence by reading its spec from the dev-toolkit additional working directory and executing its phases. **Skip the "Offer Remediation" phase of each audit** — ship-it handles remediation in Gate 5.

Each audit writes its report to `.project/reviews/` as specified in its own spec.

**Code Review:**
1. Read `standards/commands/pointers/code-review.md` from dev-toolkit
2. Execute the **"full"** review (full project, not diff-aware)
3. Write report to `.project/reviews/YYYY-MM-DD-review.md`
4. Extract `**Grade:**` field. Grade A or B = **PASS**. Otherwise = **FAIL**

**Observability Audit:**
1. Read `standards/commands/pointers/observability-audit.md` from dev-toolkit
2. Execute all phases except the remediation offer
3. Write report to `.project/reviews/YYYY-MM-DD-observability-audit.md`
4. Extract `**Compliance:**` field. "Compliant" = **PASS**. Otherwise = **FAIL**

**Security Audit:**
1. Read `standards/commands/pointers/security-audit.md` from dev-toolkit
2. Execute all phases except the remediation offer
3. Write report to `.project/reviews/YYYY-MM-DD-security-audit.md`
4. Extract `**Security posture:**` field. "Strong" or "Adequate" = **PASS**. Otherwise = **FAIL**

**Logging Coverage Audit:**
1. Read `standards/commands/pointers/logging-coverage-audit.md` from dev-toolkit
2. Execute all phases except the remediation offer
3. Write report to `.project/reviews/YYYY-MM-DD-logging-coverage-audit.md`
4. Extract `**Coverage:**` field. "Good" or "Adequate" = **PASS**. Otherwise = **FAIL**

### Gate 3: Feature State (file reads)

1. Look for active feature bundles in `.project/features/*/status`
2. If no feature bundles exist: **SKIP** (warn "No active feature bundle found", not a blocker)
3. If found, read **all** bundles:
   - Every `status` file must contain `complete` → otherwise **BLOCKER** ("Feature {slug} status is {status}, expected complete")
   - Every `todo.md` must have all `- [ ]` / `- [x]` checkboxes checked → unchecked items = **BLOCKER** with count

### Gate 4: Test Execution

1. Check if `pytest` is available (`.venv/bin/pytest` or on PATH)
2. If not available: **BLOCKER** ("pytest not found")
3. Run: `pytest -m unit --cov --cov-fail-under=85 -q`
4. Exit 0 = **PASS** (extract coverage % and test count from output)
5. Non-zero exit = **BLOCKER** (include failure summary from output)

### Gate 5: Auto-Remediation Plans

For every audit in Gate 2 that **FAIL**ed, auto-generate a remediation plan:

- Code Review → `.project/plans/code-review-remediation-plan.md`
- Observability → `.project/plans/observability-remediation-plan.md`
- Security → `.project/plans/security-remediation-plan.md`
- Logging Coverage → `.project/plans/logging-coverage-remediation-plan.md`

Each plan follows the format specified in the corresponding audit's spec:
1. Changes ordered by severity (CRITICAL first, then HIGH, MEDIUM, LOW)
2. Related changes grouped together
3. Concrete, actionable steps — specific files, specific lines, specific code changes
4. Effort flags: **[breaking]** if it changes API behavior, **[high-effort]** if it touches many files
5. A remediation checklist using markdown checkboxes (`- [ ]` unchecked, `- [x]` done), one checkbox per discrete fix

Do NOT generate plans for audits that passed.

### Gate 6: Verdict

Evaluate all gates:

- Any **BLOCKER** or **FAIL** = **NO-GO** — list all blockers as a numbered punch list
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
| Git State | PASS / FAIL | {branch}, clean/dirty |
| Code Review | PASS / FAIL | Grade {X} |
| Observability | PASS / FAIL | Compliance: {X} |
| Security | PASS / FAIL | Posture: {X} |
| Logging Coverage | PASS / FAIL | Coverage: {X} |
| Feature State | PASS / FAIL / SKIP | {slug}, status: {X} |
| Tests | PASS / FAIL | {coverage}%, {passed}/{total} passed |

## Blockers

[Numbered list of all blockers, or "None" if GO]

1. **Code Review:** Grade D — remediation plan generated
2. **Security:** Posture: Needs Improvement — remediation plan generated
3. ...

## Remediation Plans Generated

[List of plans written, or "None" if GO]
```

**Status semantics:**
- **PASS** — gate criteria met
- **FAIL** — blocker (audit didn't meet pass criteria, tests failed, uncommitted code)
- **SKIP** — gate not applicable (e.g., no feature bundle)

## Constraints

- **Run audits fresh.** Do not read old reports. Run every audit against the current committed code
- **No code modifications.** Do not modify any source or test files. Only write to `.project/reviews/` and `.project/plans/`
- **Complete punch list.** Run all gates even if early ones fail — the user needs the full picture
- **Binary verdict.** GO or NO-GO. No "GO with caveats"
- **Auto-remediate.** Generate remediation plans automatically for any failing audit — do not prompt
- **Git gate is first.** If source/test files are dirty, nothing else matters — but still run all gates for completeness
