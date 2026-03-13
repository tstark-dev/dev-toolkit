# Code Review Command

Code review against discovery document and best practices.

## Usage

```bash
/code-review              # Default: review changes on current branch
/code-review full         # Full project review
```

## Prompt

Handle code review based on args parameter.

### No args (default: diff-aware review)

Review only the changes on the current branch.

PROCESS:

1. **Determine review scope:**
   - Run `git branch --show-current`
   - **If on `feature/*` branch:** diff against base branch (`main` or `develop`)
     - Run `git merge-base HEAD main` (or develop) to find divergence point
     - Run `git diff <merge-base>..HEAD --stat` for changed file list
     - Run `git diff <merge-base>..HEAD` for full diff
   - **If on `main`:** diff against last tag, or last 5 commits if no tags
     - Run `git tag --sort=-creatordate | head -1` for latest tag
     - If tag exists: `git diff <tag>..HEAD`
     - If no tags: `git diff HEAD~5..HEAD`
   - Scope = changed files only

2. **Read discovery docs** for alignment check:
   - **Feature bundles (primary):** Read `.project/features/*/discovery.md` and `.project/features/*/plan.md` for active features
   - **Legacy fallback:** Read `.project/discoveries/*.md` and any active plan in `.project/plans/` if feature bundles don't exist

3. **Run automated tools** on changed files only:
   - Linting, type checking as applicable to the project
   - Skip tools that aren't configured for this project

4. **Review changes against discovery/plan intent:**
   - Does the implementation match what the plan said?
   - Are there deviations? Are they justified?
   - Anything the plan specified that wasn't implemented?
   - Check review checklist at `.claude/templates/review-checklist.md` if it exists
   - If checklist is missing, proceed without it — the discovery/plan alignment check is the primary review axis

5. **For each issue found:**
   - **Severity:** CRITICAL | HIGH | MEDIUM | LOW
   - **Location:** File and line number
   - **Issue:** What's wrong
   - **Why:** Why it matters
   - **Fix:** Specific recommendation

6. **Output** to `.project/reviews/YYYY-MM-DD-review.md`:
   - **Scope** header: branch name, files changed, diff stats
   - Executive summary (discovery alignment, major concerns)
   - Automated tool results
   - Findings organized by severity
   - Recommendations prioritized by impact

Focus on:
- Overengineering (unnecessary complexity)
- Verbosity (could be more concise)
- Best practice violations
- Discovery document misalignment

Be direct and specific. Actionable fixes, not vague suggestions.

### "full"

Comprehensive review of the entire project against all discovery documents.

PROCESS:
1. Read and understand ALL discovery documents:
   - **Feature bundles (primary):** `.project/features/*/discovery.md`
   - **Legacy fallback:** `.project/discoveries/` (including archived ones)
2. Read review checklist at `.claude/templates/review-checklist.md` if it exists
3. Run automated tools (linting, type checking, test coverage)
4. Work through the full codebase systematically
5. For each issue found:
   - **Severity:** CRITICAL | HIGH | MEDIUM | LOW
   - **Location:** File and line number
   - **Issue:** What's wrong
   - **Why:** Why it matters
   - **Fix:** Specific recommendation

OUTPUT:
Create `.project/reviews/YYYY-MM-DD-review.md` with:
- **Scope** header: "Full project review"
- Executive summary (discovery alignment, major concerns)
- Automated tool results
- Findings organized by severity
- Recommendations prioritized by impact

Focus on:
- Overengineering (unnecessary complexity)
- Verbosity (could be more concise)
- Best practice violations
- Discovery document misalignment

Be direct and specific. Actionable fixes, not vague suggestions.
