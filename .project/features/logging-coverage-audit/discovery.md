# Project Discovery

**Date:** 2026-03-20
**Status:** complete

## The Idea

We have `/observability-audit` for checking compliance with the observability standard (is structlog configured, are you using get_logger, etc.), but nothing that checks whether a project is logging the *right things* at the *right levels*. When something breaks at 2am, can you trace what happened from logs alone? This command fills that gap — qualitative analysis of logging coverage and level discipline.

## What We're Building

A `/logging-coverage-audit` slash command that analyzes a project's logging coverage for debuggability and operational maintenance. It checks whether significant code paths have adequate logging, whether info vs debug levels are used correctly, and whether over-logging is polluting the info stream.

This is judgment-based, not standard-based — it does not reference the observability standard. The observability standard owns *how* you log. This command owns *what* you log and *at what level*.

### Info vs Debug Level Discipline

- **Info:** Minimal. Major actions and their outcomes only. "Sync started", "sync completed, 47 records", "sync failed".
- **Debug:** Step-by-step detail within an action. "Fetching page 3", "parsed 12 rows", "skipping duplicate record abc-123".

### What It Checks

- **Coverage gaps:** Significant code paths with no logging — error handlers, external calls, state transitions, retry logic, queue processing
- **Level misclassification:** Debug-level detail logged at info (noisy in production), or major operations with no info-level presence
- **Missing outcomes:** Info statements that log an action starting but have no corresponding completion/failure log
- **Over-logging:** Debug-level detail polluting the info stream, logging in tight loops at info level

## Project Type

cli-tool (slash command spec within dev-toolkit)

## Key Requirements

- Slash command, not a CLI tool — Claude reads code and applies engineering judgment
- No dependency on observability standard — judgment-based findings, not spec violations
- Covers both under-logging (gaps) and over-logging (noise)
- Enforces info vs debug level discipline
- Output report with findings by severity
- Remediation plan with markdown checkboxes (parseable by `/ship-it`)
- Optional gate in `/ship-it` (not required for v1)

## Users/Audience

Tyler, via Claude Code slash commands during project development lifecycle.

## Success Criteria

- Running `/logging-coverage-audit` on a project identifies real coverage gaps that would matter during debugging
- Findings are actionable — specific files and code paths, not vague suggestions
- Info vs debug level misclassifications are caught
- Over-logging at info level is flagged
- Report follows same structure as other audit commands

## Technical Preferences

- Language/Framework: Markdown command spec (same as other pointers)
- Deployment: N/A — dev-toolkit slash command
- Observability: N/A
- Constraints: Judgment-based, no separate logging standard needed for v1. If patterns emerge across projects, extract a standard later.

## Open Questions

- None — resolved during discovery.

## Next Steps

Run /planning to create implementation plan.
