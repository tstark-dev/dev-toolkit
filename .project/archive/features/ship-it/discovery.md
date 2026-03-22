# Project Discovery

**Date:** 2026-03-20
**Status:** complete

## The Idea

We have multiple audit commands (`/code-review`, `/observability-audit`, `/security-audit`) that each do deep scanning in their domain. What's missing is a final gate check — a `/ship-it` command that answers "have all the audits been run, have all the issues been addressed, and is everything committed?" Without this, there's no structured way to confirm a project is actually ready to ship.

## What We're Building

A lightweight readiness gate slash command (`/ship-it`) that walks the artifact chain produced by existing audit commands and checks feature/git state. It does NOT re-scan — it reads existing reports and remediation plans.

Two pieces of work:

1. **`/ship-it` command spec** — the gate itself
2. **Standardize remediation artifact chain** — ensure all three audit commands produce consistent remediation plans with markdown checkboxes so `/ship-it` can reliably parse them

### Artifact Chain Model

Each audit produces a chain:
```
Audit Report (.project/reviews/*-audit.md or *-review.md)
  → Remediation Plan (.project/plans/*-remediation-plan.md) [if findings exist]
    → Markdown checkboxes in the plan [checked off as fixes land]
```

`/ship-it` walks each chain:
1. Report exists?
2. Has CRITICAL/HIGH findings?
3. If yes → remediation plan exists?
4. If yes → checklist items all checked off?
5. If all checked → findings considered resolved

### Additional Checks
- Feature bundle: is `todo.md` fully checked? Status `complete`?
- Git: tree clean? On feature branch? Ahead of main?

### Verdict
Go/no-go with a punch list of what's blocking.

## Project Type

cli-tool (slash command spec within dev-toolkit)

## Key Requirements

- Slash command, not a CLI tool — Claude reads and judges, no bash script
- No re-scanning — reads existing artifacts only
- No date-based staleness — checks verdict + remediation completion
- Fast (seconds, not minutes)
- Produces clear go/no-go verdict
- Punch list of blockers when no-go
- Requires standardizing remediation output across existing audit commands

## Users/Audience

Tyler, via Claude Code slash commands during project development lifecycle.

## Success Criteria

- Running `/ship-it` on a project with passing audits and clean state produces a green-light verdict
- Running `/ship-it` on a project with missing audits or unresolved findings produces a clear punch list
- All three audit commands produce parseable remediation plans with checkboxes
- The whole thing runs in seconds

## Technical Preferences

- Language/Framework: Markdown command spec (same as other pointers)
- Deployment: N/A — dev-toolkit slash command
- Observability: N/A
- Constraints: Must not duplicate scanning work. Must be parseable from existing report formats.

## Open Questions

- Should `/ship-it` require ALL three audits, or just the ones relevant to the project? (e.g., a CLI tool might not need observability-audit)
- What's the minimum set of audits for a go? Just code-review? All three?
- Should it check for test passage (pytest exit code) or just that testing standard compliance was reviewed?

## Next Steps

Run /planning to create implementation plan.
