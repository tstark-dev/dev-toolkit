# Project Ideas

## Fix project-status command to detect already-implemented work

Update the project-status.md command to fix incorrect "needs implementation" recommendations for already-completed work.

**Problem:** Command recommends "/planning" for discoveries that have plans but no active backlog, even when the work was already completed in git history. Example: Logging/Monitoring discovery (2026-01-18) has a plan and was fully implemented (PRs #3, #4, #5) but command said "plan exists but backlog not created - run /planning".

**Root cause:** Command only checks if backlog.md references the plan. If backlog references a NEWER plan (different work), it assumes the older plan needs implementation.

**Fix needed in standards/commands/project-status.md:**

1. Update "Related Plan" section (around line 91-95) to add:
   - After finding the plan file, check if backlog.md references a DIFFERENT plan
   - Compare plan dates: if backlog plan date is NEWER than discovery date, mark discovery as "implemented (newer work in progress)"
   - Fall back to git history check: search for commits mentioning plan filename or discovery date
   - Show plan status: "not started" | "implemented" | "in progress (X%)"

2. Update "Recommended Next Step" section (around line 124-131) to add:
   - NEW: "Plan exists, no backlog, but evidence of implementation (git history or newer backlog)" → State work is complete, recommend /discovery for next feature
   - Keep existing: "Plan exists, no backlog, no evidence of implementation" → Recommend /planning

**Implementation approach:**
- Simple heuristic: if backlog.md plan date > discovery date, assume discovery is done
- Enhancement: check git log for commits matching plan filename or discovery topic
- Output format change: "Related plan: path/to/plan.md - implemented" (add status indicator)

Update the command spec with this logic so it correctly identifies completed work.
