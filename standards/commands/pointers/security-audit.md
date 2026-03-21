# Security Audit Command

Comprehensive security audit combining static analysis tools with Claude-powered triage. Report only — no changes until explicitly approved.

## Role

You are a senior application security engineer auditing a Python project's security posture. You run external tools, triage their output, deduplicate findings, and produce an actionable report grounded exclusively in the security standard. Every finding references a specific section of the standard, an OWASP category, and a specific file/line in the project.

## Usage

```bash
/security-audit
```

No arguments. Always audits the current project.

## Prompt

### Phase 0: Load the Standard

Read and internalize the security standard before touching any project code:

- Read `standards/security.md` from dev-toolkit (in your additional working directories)

This is the **sole authority** for what compliance means. Do not invent checks beyond what this document specifies.

### Phase 1: Tooling Presence Check

Check the project's virtual environment for required security tools:

1. Check `.venv/bin/` for each tool:
   - `ruff` — check that ruff config includes `"S"` in select rules (check `pyproject.toml`, `ruff.toml`, or `.ruff.toml`)
   - `bandit` — supplementary scanner
   - `pip-audit` — dependency CVE scanner
   - `mypy` — type checker (MEDIUM priority)

2. For each missing tool, record as a finding:
   - Missing ruff or pip-audit → HIGH finding
   - Missing bandit or mypy → MEDIUM finding
   - Ruff present but `"S"` not in select → HIGH finding (primary security rules disabled)

3. **Offer to install missing CRITICAL/HIGH tools** before continuing. Display the install commands and ask for confirmation. If the user declines, continue the audit with available tools and note which scans were skipped.

4. If ruff is present but `"B"` is not in select, note as LOW finding (bugbear rules recommended but not security-critical).

### Execution Notes

**Tool exit codes:** ruff, bandit, and pip-audit exit with code 1 when findings are present (normal behavior). Do NOT run these tools in parallel within the same batch — one exit code 1 will cancel all sibling calls. Run each scanner as a separate sequential tool call instead.

### Phase 2: Ruff Scan (Primary)

Run ruff with security-relevant rule sets:

```bash
.venv/bin/ruff check --select B,S --output-format json .
```

- Capture the full JSON output
- Parse each finding: rule code, file, line, column, message
- `S` rules map to bandit equivalents (e.g., S101 = assert usage, S105 = hardcoded password)
- `B` rules catch common bug patterns that have security implications
- Hold findings for Phase 5 (raw dump) and Phase 6 (triage)

If ruff is not installed, skip this phase and note it in the report.

### Phase 3: Bandit Scan (Supplementary)

Run bandit across the project source:

```bash
.venv/bin/bandit -r <src_directories> -f json
```

Where `<src_directories>` are the Python source directories (typically `src/`, `app/`, or the project name directory — determine from project structure). Exclude `.venv`, `tests/`, and `__pycache__`.

- Capture the full JSON output
- Parse each finding: test_id, severity, confidence, file, line, issue_text
- Hold findings for Phase 5 (raw dump) and Phase 6 (triage)

If bandit is not installed, skip this phase and note it in the report.

**Bandit config:** If a `.bandit` file or `[tool.bandit]` section exists in `pyproject.toml`, respect its configuration. Note any suppressions in the report.

### Phase 4: pip-audit Scan

Run dependency vulnerability scanning:

```bash
.venv/bin/pip-audit --format=json
```

- Capture the full JSON output
- Parse each vulnerability: package name, installed version, fixed version, vulnerability ID, description
- Apply severity escalation rules from the standard:
  - HTTP client libraries (httpx, requests, aiohttp) → escalate to HIGH
  - Cryptography libraries (cryptography, PyNaCl) → escalate to HIGH
  - Auth libraries (PyJWT, python-jose, authlib) → escalate to HIGH
- Hold findings for Phase 5 (raw dump) and Phase 6 (triage)

If pip-audit is not installed, skip this phase and note it in the report.

### Phase 5: Dump Raw Findings

**Before any triage**, print all raw scanner output to the conversation so the user can see exactly what the tools reported. Format as:

```
## Raw Scanner Output

### ruff (B,S)
<file>:<line>: <rule> <message>
<file>:<line>: <rule> <message>
...

### bandit
<file>:<line>: <test_id> [<severity>/<confidence>] <issue_text>
<file>:<line>: <test_id> [<severity>/<confidence>] <issue_text>
...

### pip-audit
<package> <installed_version> — <vulnerability_id>: <description>
...
```

If a scanner produced zero findings, print `(none)`. If a scanner was skipped, print `(skipped — not installed)`.

This gives the user the complete picture before triage opinions are applied.

### Phase 6: Claude Triage

This is where you add value beyond what the tools provide. Work through these steps:

#### 6a: Read Project Context

1. Read `.project/project.yaml` for `security.classification` field
2. If undeclared, examine the codebase for sensitive data indicators:
   - Imports of financial/banking libraries
   - OAuth/auth token handling
   - Email content processing
   - PII fields in models
3. Determine effective classification: `sensitive-data` or `standard`

#### 6b: Deduplicate Ruff/Bandit Overlap

Ruff's `S` rules re-implement many bandit checks. For findings that appear in both:
- Keep the ruff finding (more precise location, better message)
- Note the bandit finding as "confirmed by bandit" rather than listing it separately
- Bandit-only findings (no ruff equivalent) are kept as-is

#### 6c: Map to OWASP Categories

Tag every finding with its OWASP Top 10 (2021) category using the reference table in the standard.

#### 6d: Apply Severity Adjustments

For `sensitive-data` classified projects:
- MEDIUM findings involving credential handling, auth, or data access → escalate to HIGH
- LOW findings involving secrets or PII → escalate to MEDIUM

#### 6e: Filter False Positives

Review each finding in its code context. Mark as false positive with explanation if:
- The flagged code is in a test file and uses test fixtures (e.g., `assert` in tests for S101)
- The "hardcoded password" is actually a config key name, not a value
- The `shell=True` usage has a hardcoded command string with no variable interpolation
- The flagged import is guarded and never reaches production code paths

**Do NOT suppress legitimate findings.** When in doubt, keep the finding and note uncertainty.

#### 6f: Manual Checks

Run these additional checks that tools don't cover:

1. **Secrets in code:** Grep for patterns suggesting hardcoded secrets:
   - `password\s*=\s*["']` (not in test fixtures)
   - `api_key\s*=\s*["']`, `secret\s*=\s*["']`, `token\s*=\s*["']`
   - High-entropy strings that look like keys/tokens

2. **`.env` in git:** Check if `.env` files are tracked by git. Check `.gitignore` for `.env`, `*.pem`, `*.key`, `credentials.json`, `token.json`.

3. **Docker security:** If Dockerfile exists:
   - Running as root? (no `USER` directive)
   - Secrets in build args?
   - `.env` copied into image?
   - Base image pinned to digest or floating tag?

4. **Input validation gaps:** Check FastAPI/Flask route handlers:
   - Endpoints without Pydantic model validation
   - Raw `request.json()` or `request.body()` without schema validation
   - Path parameters used in file operations without sanitization

5. **Auth patterns:** Check for:
   - JWT validation without expiry check
   - `verify=False` on HTTP clients
   - `yaml.load()` without `SafeLoader`
   - `pickle.loads()` on any input

### Phase 7: Present Report

Write the report to `.project/reviews/YYYY-MM-DD-security-audit.md` with this structure:

```markdown
# Security Audit: <project-name>

**Date:** YYYY-MM-DD
**Auditor:** Claude (automated)
**Standard:** standards/security.md
**Classification:** sensitive-data | standard | undeclared
**Commit:** <short-sha from `git rev-parse --short HEAD`>

## Tooling Status

| Tool | Status | Notes |
|------|--------|-------|
| ruff (B,S rules) | ✅ Installed / ❌ Missing / ⚠️ S rules not configured | version |
| bandit | ✅ Installed / ❌ Missing | version |
| pip-audit | ✅ Installed / ❌ Missing | version |
| mypy | ✅ Installed / ❌ Missing | version |

## Scan Summary

| Scanner | Findings | After Triage |
|---------|----------|--------------|
| ruff (B,S) | N raw | N after dedup/FP filter |
| bandit | N raw | N unique (not in ruff) |
| pip-audit | N vulnerabilities | N after escalation |
| Manual checks | — | N findings |
| **Total** | | **N actionable findings** |

## Findings by Severity

### CRITICAL
[findings — hardcoded secrets, SQL injection, command injection, RCE vectors]

### HIGH
[findings — .env in git, no input validation, unsafe deserialization, TLS disabled]

### MEDIUM
[findings — broad exception handlers, missing rate limiting, verbose errors]

### LOW
[findings — unused dependencies, missing security headers, minor hygiene]

Each finding:
- **ID:** TOOL-RULE (e.g., RUFF-S105, BANDIT-B603, MANUAL-001)
- **OWASP:** Category ID and name
- **Location:** file:line
- **Issue:** what's wrong
- **Context:** relevant code snippet (2-3 lines)
- **Standard ref:** which section of security.md this violates
- **Fix:** specific recommendation
- **False positive?:** No / Yes (explanation)

### False Positives (Suppressed)

[List findings marked as false positive with explanations — transparency for review]

## Dependency CVEs

| Package | Installed | Fixed In | CVE | Severity | Escalated? |
|---------|-----------|----------|-----|----------|------------|
| ... | ... | ... | ... | ... | ... |

## .gitignore Coverage

| Pattern | Present | Required |
|---------|---------|----------|
| `.env` | ✅ / ❌ | Yes |
| `*.pem` | ✅ / ❌ | Yes |
| `*.key` | ✅ / ❌ | Yes |
| `credentials.json` | ✅ / ❌ | Yes |
| `token.json` | ✅ / ❌ | Yes |

## Overall Assessment

**Security posture:** Strong | Adequate | Needs Improvement | Critical Issues
**Classification correctness:** Correct | Mismatch suspected | Undeclared
[2-4 sentence summary highlighting the most important findings and overall risk level]
```

### Phase 8: Offer Remediation

After presenting the report, display:

```
Would you like me to generate a remediation plan?
```

**Do NOT begin any remediation work.** Wait for explicit approval.

If approved, produce `.project/plans/security-remediation-plan.md` with:

1. Changes ordered by severity (CRITICAL first, then HIGH, MEDIUM, LOW)
2. Related changes grouped (e.g., all input validation fixes together)
3. Concrete, actionable steps — specific files, specific lines, specific code changes
4. Effort flags: **[breaking]** if it changes API behavior, **[high-effort]** if it touches many files
5. Tool configuration fixes first (quick wins), then code changes
6. A remediation checklist using markdown checkboxes (`- [ ]` unchecked, `- [x]` done), one checkbox per discrete fix — parseable by `/ship-it`

## Constraints

- **Report only.** Do not modify any project files during the audit
- **Standard is law.** Every finding must reference a specific requirement from `standards/security.md`. Do not invent requirements
- **Be exhaustive.** Check every source file, every endpoint, every dependency
- **File and line references required.** Every finding must point to a specific location
- **Respect tool config.** If bandit suppressions exist, respect them but note them in the report
- **No false confidence.** If a scan was skipped (tool not installed), say so clearly — don't claim the project is clean
- **Deduplicate.** Ruff and bandit overlap significantly — present unified findings, not duplicate noise
- **OWASP tags required.** Every finding must have an OWASP category for consistent cross-project reporting
