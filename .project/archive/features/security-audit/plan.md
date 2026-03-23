# Plan: Security Audit Command

**Created:** 2026-03-20
**Discovery:** .project/features/security-audit/discovery.md

## Goal

Create a `/security-audit` command that combines external static analysis tools (ruff with security rules, bandit, pip-audit) with Claude-powered triage to produce actionable, context-aware security reports for Python projects handling sensitive data.

## Context

- Apps handle financial aggregator data, email, auth — security is critical
- User already runs ruff, mypy, bandit, pip-audit
- Apps accept internal REST traffic (firewalled, not public, but still exposed)
- Mirrors `/observability-audit` pattern: standard defines requirements, command checks compliance
- No `standards/security.md` exists yet — must create both the standard and the command

## Implementation Steps

### Step 1: Create `standards/security.md`

Normative security standard. Covers: required tooling (with severity if missing), ruff security configuration (`select = ["B", "S"]` for bugbear + bandit rules), application classification (sensitive-data vs standard from project.yaml), dependency CVE policy (HTTP/crypto/auth = automatic HIGH), input validation, auth & secrets management, OWASP Top 10 reference table, anti-patterns. Explicit rule: internal-only exposure does NOT reduce severity.

### Step 2: Create `standards/commands/pointers/security-audit.md`

Command spec with 7 phases:
- Phase 0: Load standard
- Phase 1: Tooling presence check — ruff (with `["B", "S"]` rule config), bandit, pip-audit, mypy. Offer install with confirmation. Ruff `"S"` rules are the primary security scanner; standalone bandit is supplementary.
- Phase 2: Ruff scan — Primary scanner. Run `ruff check --select B,S --output-format json`. Catches bugbear + bandit rules at ruff speed.
- Phase 3: Bandit scan — Supplementary. Run `bandit -r <src> -f json`. Catches checks ruff hasn't re-implemented.
- Phase 4: pip-audit scan — Run `pip-audit --format=json`. Dependency CVEs.
- Phase 5: Claude triage (OWASP mapping, severity adjustment, deduplicate ruff/bandit overlap, false positive filtering, manual checks)
- Phase 6: Report to `.project/reviews/YYYY-MM-DD-security-audit.md`
- Phase 7: Offer remediation plan

### Step 3: Create `.claude/commands/security-audit.md`

Pointer file referencing the command spec.

### Step 4: Update `CLAUDE.md`

Add `/security-audit` and `/observability-audit` to slash commands list. Add `standards/security.md` to references.

## Files

- `standards/security.md` — New
- `standards/commands/pointers/security-audit.md` — New
- `.claude/commands/security-audit.md` — New
- `CLAUDE.md` — Update

## Dependencies

None. All markdown specification files.

## Standards Compliance

- **Deployment:** n/a
- **Observability:** n/a

## Testing

- Run `/security-audit` in a real project (financial-sync or spending-sentinel)
- Verify bandit/pip-audit JSON consumption
- Verify tooling presence check

## Risks

- Bandit-to-OWASP mapping is approximate — may need iteration
- Command spec will be ~400-500 lines (matches observability-audit precedent)

## Open Questions

- Respect `.bandit` config files? (Recommend yes)
- `--fix` mode? (Recommend no for v1)
- Finding persistence between runs? (Recommend no for v1)
