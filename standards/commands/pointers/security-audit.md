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

### Phase 0: Check Prior Audit History

Before scanning any code, check `.project/archive/audits/` for recent prior audit cycles:

1. Find the most recent archived directory (e.g., `.project/archive/audits/2026-03-22/`)
2. If it contains `security.md`, read it
3. Catalog all checked-off items (`- [x]`) — these are resolved findings from the prior cycle
4. **Do not re-flag resolved findings** unless you can demonstrate a genuine regression:
   - The fix was reverted (code changed back to the problematic state)
   - The fix was incorrect (the vulnerability/issue still exists despite the change)
   - A new change reintroduced the same pattern in a different location
5. If no prior audits exist, proceed normally

6. **Code review check:** If `.project/audits/code-review.md` does not exist, warn:
   ```
   ⚠️ No current code review found. Continue without code review?
   ```
   Wait for confirmation. If the user declines, stop — they should run `/code-review` first. If they confirm, proceed normally.

### Phase 1: Load the Standard

Read and internalize the security standard before touching any project code:

- Read `standards/security.md` from dev-toolkit (in your additional working directories)

This is the **sole authority** for what compliance means. Do not invent checks beyond what this document specifies.

### Phase 2: Tooling Presence Check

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

### Phase 3: Ruff Scan (Primary)

Run ruff with security-relevant rule sets:

```bash
.venv/bin/ruff check --select B,S --output-format json .
```

- Capture the full JSON output
- Parse each finding: rule code, file, line, column, message
- `S` rules map to bandit equivalents (e.g., S101 = assert usage, S105 = hardcoded password)
- `B` rules catch common bug patterns that have security implications
- Hold findings for Phase 6 (raw dump) and Phase 7 (triage)

If ruff is not installed, skip this phase and note it in the report.

### Phase 4: Bandit Scan (Supplementary)

Run bandit across the project source:

```bash
.venv/bin/bandit -r <src_directories> -f json
```

Where `<src_directories>` are the Python source directories (typically `src/`, `app/`, or the project name directory — determine from project structure). Exclude `.venv`, `tests/`, and `__pycache__`.

- Capture the full JSON output
- Parse each finding: test_id, severity, confidence, file, line, issue_text
- Hold findings for Phase 6 (raw dump) and Phase 7 (triage)

If bandit is not installed, skip this phase and note it in the report.

**Bandit config:** If a `.bandit` file or `[tool.bandit]` section exists in `pyproject.toml`, respect its configuration. Note any suppressions in the report.

### Phase 5: pip-audit Scan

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
- Hold findings for Phase 6 (raw dump) and Phase 7 (triage)

If pip-audit is not installed, skip this phase and note it in the report.

**Skipped packages:** pip-audit only checks PyPI. Local/private packages (e.g., `fbnapps-logging`) will show as "Dependency not found on PyPI and could not be audited." This is expected — note the skip in raw output but do NOT flag it as a finding. These packages are audited separately at their source.

### Phase 6: Dump Raw Findings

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

### Phase 7: Claude Triage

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

### Phase 8: Present Report (Conversation Only)

Display the full report **in the conversation** — do NOT write it to disk. Include:

- Tooling status table (tool | status | version)
- Scan summary (scanner | raw findings | after triage)
- Findings by severity (CRITICAL/HIGH/MEDIUM/LOW) with each finding showing: ID, OWASP category, location, issue, code context, standard ref, fix recommendation, false positive status
- False positives (suppressed) with explanations
- Dependency CVEs table
- .gitignore coverage table
- Overall assessment (security posture + classification correctness + summary)

This is the detailed investigative view. The user sees everything here. Only the actionable remediation items persist to disk (Phase 8).

### Phase 9: Write Audit Plan

Create `.project/audits/` if it doesn't exist, then write `.project/audits/security.md`:

```markdown
# Security Audit: <project-name>

**Date:** YYYY-MM-DD
**Commit:** <short-sha>
**Assessment:** Strong | Adequate | Needs Improvement | Critical Issues
**Findings:** N critical, N high, N medium, N low | N false positives suppressed

## Remediation

### CRITICAL
- [ ] [CRITICAL] Description — `file:line` — OWASP: category — fix guidance
- [ ] ...

### HIGH
- [ ] [HIGH] Description — `file:line` — OWASP: category — fix guidance
- [ ] ...

### MEDIUM
- [ ] [MEDIUM] Description — `file:line` — fix guidance
- [ ] ...

### LOW
- [ ] [LOW] Description — `file:line` — fix guidance
- [ ] ...
```

Each checklist item must be self-contained: what's wrong, where, and how to fix it. Group related changes (e.g., all input validation fixes together). Flag items as **[breaking]** if they change API behavior or **[high-effort]** if they touch many files. Put tool configuration fixes first (quick wins), then code changes.

If the audit found zero actionable findings (all clean or all false positives), still write the file with an empty Remediation section — the summary header records that the audit ran.

## Constraints

- **Report only.** Do not modify any project files during the audit
- **Standard is law.** Every finding must reference a specific requirement from `standards/security.md`. Do not invent requirements
- **Be exhaustive.** Check every source file, every endpoint, every dependency
- **File and line references required.** Every finding must point to a specific location
- **Respect tool config.** If bandit suppressions exist, respect them but note them in the report
- **No false confidence.** If a scan was skipped (tool not installed), say so clearly — don't claim the project is clean
- **Deduplicate.** Ruff and bandit overlap significantly — present unified findings, not duplicate noise
- **OWASP tags required.** Every finding must have an OWASP category for consistent cross-project reporting

## Final Output

After the audit plan is written, end with:

```
next: run /observability-audit
```
