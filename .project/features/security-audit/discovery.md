# Project Discovery

**Date:** 2026-03-20
**Status:** complete

## The Idea

Apps in this ecosystem access sensitive information from external services — financial aggregators, email providers, etc. A security audit command that combines proven external static analysis tools with Claude's ability to read context and triage findings would catch real issues without drowning in false positives. Bandit does the pattern matching; Claude does the thinking.

## What We're Building

A `/security-audit` command spec for dev-toolkit. Two-stage security analysis:

1. **External scan** — Run `bandit` (code) and `pip-audit` (dependencies) against the project
2. **Claude triage** — Read scan results as JSON, cross-reference actual source code, classify each finding with severity and OWASP category, filter false positives, produce a prioritized report

## Project Type

command-spec (dev-toolkit standard, not a deployable project)

## Key Requirements

- **Python-only (v1)** — Bandit and pip-audit scope this to Python projects
- **Tooling presence is a security finding** — Missing tools in the project's `.venv` are findings themselves:
  - `bandit` not installed → CRITICAL (core security scanner missing)
  - `pip-audit` not installed → CRITICAL (dependency CVE scanning missing)
  - `ruff` not installed → MEDIUM (catches code quality issues that overlap with security — bare excepts swallowing errors, mutable defaults, etc.)
  - `mypy` not installed → MEDIUM (type errors in security-sensitive code paths can mask bugs)
  - The command should offer to install missing tools (with user confirmation) before continuing
- **Hybrid severity model** — Each finding gets a severity level (HIGH / MEDIUM / LOW / FALSE-POSITIVE) plus an OWASP category tag (e.g., A03:Injection, A01:Broken Access Control)
- **Context-aware triage** — Command reads `project.yaml` to understand app type. Financial/sensitive-data apps get stricter severity classification (e.g., logging raw API responses = HIGH in a financial app, MEDIUM otherwise). Apps not exposed to the public internet still receive full-severity findings — firewall rules are a defense layer, not a reason to downgrade. Internal services accepting REST traffic from other apps face real injection, auth, and lateral movement risks.
- **Dependency CVE escalation** — Any CVE in a dependency that handles HTTP, crypto, or auth is automatically HIGH regardless of base CVSS score
- **Report to stdout** — Structured findings with severity, OWASP tag, file:line, context, and recommendation
- **Optional remediation plan** — Offered after report, written to `.project/plans/security-remediation-plan.md` with user approval
- **Mirrors `/observability-audit` pattern** — Load standard → scan → triage → report → offer remediation

## Users/Audience

Tyler, running against projects in the dev-toolkit ecosystem — particularly services that handle sensitive data from financial aggregators and email providers.

## Success Criteria

- Command runs bandit + pip-audit and produces a single prioritized report
- False positives are identified and explained, not just hidden
- Findings are actionable — each one says what to fix and why it matters in this app's context
- Missing security tooling is surfaced as a critical gap, not silently skipped
- Remediation plan is optional and user-gated

## Technical Preferences

- Language/Framework: Command spec (markdown), tools are Python (bandit, pip-audit, ruff, mypy)
- Deployment: n/a — this is a dev-toolkit command standard
- Observability: n/a
- Constraints: Must work with projects using `.venv` for virtual environments

## Open Questions

- Should the command check for `.bandit` config files and respect project-level exclusions?
- Should there be a `--fix` mode that applies safe auto-fixes (e.g., replacing string-formatted SQL with parameterized queries), or is that too aggressive for v1?
- Should findings persist between runs (to track "was this addressed") or is each run standalone?

## Next Steps

Run /planning to create implementation plan.
