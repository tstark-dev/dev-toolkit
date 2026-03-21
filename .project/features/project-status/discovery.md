# Project Discovery

**Date:** 2026-03-20
**Status:** complete

## The Idea

/ship-it tried to be both "where am I?" and "run everything to verify" — and the "run everything" part made it too heavy for a quick status check. The insight: split those two concerns apart. A read-only dashboard that instantly shows project state by reading the filesystem and comparing git SHAs. No actions, no prompts, no scanning. Audits are just audits you run when you want to — /project-status tells you which ones are stale.

## What We're Building

A `/project-status` slash command that replaces `/ship-it`. Pure read-only status dashboard that shows:

1. **Ideas** — count of captured ideas from `.project/ideas/`
2. **Features** — each feature's status, todo progress (checked/total), and next unchecked item
3. **Audit freshness** — whether each audit is current, stale, or never run, determined by comparing the commit SHA stamped in the last audit report against HEAD

### Audit Freshness Logic

Each audit report includes a `**Commit:** <sha>` field. To determine freshness:

1. Read the latest report for each audit type from `.project/reviews/`
2. Extract the commit SHA from the report
3. Run `git diff --name-only <audit-sha> HEAD` — if every changed file starts with `.project/`, the audit is still current; otherwise it's stale
4. Also check `git status` for uncommitted non-`.project/` files — if any exist, all audits are stale regardless of SHA

### Enabling Change: Audit Report SHA Stamping

Current audit report formats don't include a commit SHA. Each audit spec's output format needs a `**Commit:** <sha>` field added to the report header. This is the one change that makes the freshness check possible.

## What We're Replacing

- `/ship-it` is fully retired — spec archived, removed from CLAUDE.md
- `/project-status` takes its place in the command list
- `/startup`'s state machine updated to reference `/project-status` instead of `/ship-it`

## Key Requirements

- Read-only — never runs audits, tests, or any analysis
- Instant — only reads files and runs git commands
- Shows ideas count, feature states with todo progress, audit freshness
- No prompts, no "would you like to...", no next-action suggestions
- Reports live in `.project/reviews/` (consistent with existing audit output paths)
- Audit staleness accounts for both committed and uncommitted changes

## Success Criteria

- Running `/project-status` gives a complete snapshot in under 2 seconds
- Audit freshness is accurate — "current" means no non-`.project/` code has changed since the audit ran
- /ship-it is fully retired with no references remaining

## Technical Preferences

- Implementation: slash command spec in `standards/commands/pointers/project-status.md`
- No new tooling or scripts — it's a Claude command spec that reads files and runs git commands

## Open Questions

- None — design was fully worked through in discovery conversation

## Next Steps

Run /planning to create implementation plan.
