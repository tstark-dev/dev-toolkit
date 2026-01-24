# Idea: Capture Ideas System

## Summary

Add a `/capture-idea` command to dev-toolkit that provides a lightweight way to capture ideas without the pressure of planning or implementation.

## Problem

Ideas come up during development sessions but don't have a clear home:
- Too informal for GitHub issues
- Too ephemeral for CLAUDE.md
- Get lost in session summaries
- Don't fit in discoveries (which imply intent to plan/build)

## Proposed Solution

### Directory Structure

```
.project/
  ideas/
    2026-01-24-tab-structure.md
    2026-01-24-debt-attack-strategies.md
    ...
```

### `/capture-idea` Command

**Purpose:** Freeform conversation to capture an idea with context and rationale.

**Process:**
1. User invokes `/capture-idea` (optionally with a short title)
2. Agent asks clarifying questions to flesh out the idea
3. Conversation explores: what, why, rough scope, any constraints
4. Agent writes idea file to `.project/ideas/{date}-{slug}.md`

**Output Format (suggestion):**
```markdown
# Idea: {Title}

**Captured:** {date}
**Status:** raw | refined | promoted | rejected

## Context
Why did this idea come up? What problem does it solve?

## Description
What is the idea? What would it look like?

## Open Questions
Things to figure out later.

## Related
Links to other ideas, discoveries, or plans if relevant.
```

### Key Principles

1. **Low friction** - Capture first, refine later
2. **No commitment** - Ideas don't need to become plans
3. **Searchable** - One idea per file, date-stamped
4. **Promotable** - Can graduate to discovery/planning when ready

### Future Enhancements (optional)

- `/ideas` command to list/browse existing ideas
- `/promote-idea` to convert an idea into a discovery
- Status workflow: raw → refined → promoted/rejected
- Tags or categories

## First Idea to Capture

Once implemented, use it to capture this idea from spending-sentinel:

**Tab Structure for Spending Sentinel**

Tabs: Dashboard | Accounts | Transactions | Budget | Debt Tracker | (Settings later)

- **Accounts** - View all accounts with balances, add/edit/remove accounts, balance trends, last sync date
- **Budget** - Category breakdown with progress bars, budget limit management
- **Debt Tracker** - Define debts, explore payoff strategies (avalanche/snowball/custom), visualize progress, what-if scenarios

The key insight: Accounts comes before Transactions because accounts are the foundation - you need to know what accounts exist before viewing their transactions.
