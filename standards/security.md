# Security Standard

All Python projects handling sensitive data (financial aggregator credentials, email, auth tokens) must pass static analysis and dependency auditing. Internal-only network exposure does NOT reduce severity — compromised internal services can pivot laterally.

## Purpose

- Catch common vulnerability patterns before deployment
- Ensure dependencies are free of known CVEs
- Enforce secrets management discipline
- Provide OWASP-aligned categorization for consistent reporting

---

## Application Classification

Projects declare their classification in `project.yaml`:

```yaml
security:
  classification: sensitive-data  # or standard
```

- **sensitive-data:** Handles credentials, financial data, PII, auth tokens, or email. Severity escalations apply (see Triage Rules).
- **standard:** No sensitive data handling. Standard severity levels apply.

If undeclared, the audit assumes **standard** and flags the gap. Projects handling any of the following are **sensitive-data** regardless of declaration: bank credentials, OAuth tokens, API keys for financial services, email content, PII.

---

## Required Tooling

| Tool | Purpose | Priority | Install |
|------|---------|----------|---------|
| ruff (`select = ["B", "S"]`) | Primary security scanner — bugbear + bandit rules at ruff speed | CRITICAL | `pip install ruff` |
| bandit | Supplementary scanner — catches checks ruff hasn't re-implemented | MEDIUM | `pip install bandit` |
| pip-audit | Dependency CVE scanning | CRITICAL | `pip install pip-audit` |
| mypy | Type checking catches implicit `Any` paths that bypass validation | MEDIUM | `pip install mypy` |

**Ruff is the primary security scanner.** Its `S` ruleset re-implements most bandit checks with better performance and fewer false positives. Standalone bandit is supplementary — it catches a long tail of checks ruff hasn't yet absorbed.

### Ruff Configuration

Projects must include bugbear and bandit rules in their ruff config (`pyproject.toml` or `ruff.toml`):

```toml
[tool.ruff.lint]
select = ["B", "S"]  # minimum — projects may select additional rule sets
```

### Bandit Configuration

Projects MAY use a `.bandit` config file or `pyproject.toml [tool.bandit]` section to suppress known false positives. Suppressions must include a comment explaining why the suppression is safe.

---

## Dependency Security

### CVE Policy

| Severity | SLA | Action |
|----------|-----|--------|
| CRITICAL | Immediate | Block deployment until resolved |
| HIGH | 7 days | Plan remediation, track in issue |
| MEDIUM | 30 days | Address in next planned work |
| LOW | Best effort | Fix when touching related code |

### Severity Escalation

The following dependency categories are escalated to HIGH regardless of base CVSS score:

- **HTTP client libraries** (httpx, requests, aiohttp) — network-facing attack surface
- **Cryptography libraries** (cryptography, PyNaCl, pycryptodome) — crypto failures are silent
- **Authentication libraries** (PyJWT, python-jose, authlib) — auth bypass = full compromise

---

## Input Validation

### Requirements

- All external input (HTTP request bodies, query parameters, headers) MUST be validated before use
- Use Pydantic models or equivalent schema validation — not manual type checks
- Reject unknown fields by default (`model_config = ConfigDict(extra="forbid")`)
- Validate at the boundary, trust internally

### Anti-Patterns

- **No validation on request handlers** — every endpoint must validate its input
- **String concatenation for SQL** — use parameterized queries exclusively
- **Unvalidated path construction** — use `pathlib` and validate against a base directory
- **Trusting Content-Type headers** — validate the actual content, not the header

---

## Auth & Secrets Management

### Secrets

- **Never hardcode** secrets, API keys, tokens, or passwords in source code
- **Never commit** `.env` files, credential files, or key material to git
- Secrets must come from environment variables or a secrets manager
- `.gitignore` must include: `.env`, `*.pem`, `*.key`, `credentials.json`, `token.json`

### Authentication

- Use established libraries (PyJWT, authlib) — never roll custom JWT/token validation
- Validate token expiration, issuer, and audience on every request
- Use constant-time comparison for secrets (`hmac.compare_digest`, not `==`)

---

## OWASP Top 10 (2021) Reference

Findings are tagged with OWASP categories for consistent reporting:

| ID | Category | Common Findings |
|----|----------|----------------|
| A01 | Broken Access Control | Missing auth checks, IDOR, path traversal |
| A02 | Cryptographic Failures | Weak hashing, hardcoded keys, HTTP for sensitive data |
| A03 | Injection | SQL injection, command injection, SSTI |
| A04 | Insecure Design | Missing rate limiting, no input validation architecture |
| A05 | Security Misconfiguration | Debug mode in prod, default credentials, verbose errors |
| A06 | Vulnerable Components | Known CVEs in dependencies |
| A07 | Auth Failures | Weak passwords, missing MFA, broken session management |
| A08 | Data Integrity Failures | Unsigned updates, insecure deserialization |
| A09 | Logging & Monitoring | Insufficient logging, no alerting on auth failures |
| A10 | SSRF | Unvalidated URLs in server-side requests |

---

## Anti-Patterns

Code review and security audit will flag these:

### CRITICAL — Immediate fix required

- **Hardcoded secrets** — API keys, passwords, tokens in source code (A02)
- **SQL string concatenation** — `f"SELECT * FROM {table}"` or `"SELECT * FROM " + table` (A03)
- **`shell=True` with user input** — command injection via `subprocess.run(cmd, shell=True)` (A03)
- **`eval()` / `exec()` with external input** — arbitrary code execution (A03)
- **Pickle deserialization of untrusted data** — `pickle.loads()` on network input (A08)
- **Hardcoded cryptographic keys** — encryption keys in source (A02)

### HIGH — Fix before next deployment

- **`.env` committed to git** — secrets in version control (A02)
- **No input validation on endpoints** — request handlers without Pydantic models (A04)
- **`yaml.load()` without `SafeLoader`** — arbitrary code execution via YAML (A08)
- **`subprocess.run()` with `shell=True`** — even without direct user input, prefer explicit args (A03)
- **JWT validation without expiry/issuer check** — token reuse attacks (A07)
- **`requests` or `httpx` with `verify=False`** — TLS verification disabled (A02)
- **Temp files with predictable names** — use `tempfile` module (A01)

### MEDIUM — Address in planned work

- **Broad exception handlers** — `except Exception: pass` hiding security errors (A09)
- **Missing rate limiting** — endpoints without throttling (A04)
- **Verbose error responses** — stack traces or internal details in API responses (A05)
- **`os.system()` usage** — prefer `subprocess.run()` with explicit args (A03)
- **Disabled type checking** — `# type: ignore` on security-relevant code paths (A04)

### LOW — Fix when touching related code

- **Unused dependencies** — larger attack surface (A06)
- **Overly broad file permissions** — `chmod 777` or world-readable secrets (A01)
- **Missing security headers** — no CORS, CSP, or HSTS configuration (A05)
- **Logging sensitive data** — covered by observability standard but cross-referenced here (A09)

---

## Network Exposure

All projects in this ecosystem accept internal REST traffic. While not public-facing, internal services are still exposed to:

- Lateral movement from compromised adjacent services
- Credential theft from any service with network access
- Man-in-the-middle on unencrypted internal traffic

**Internal-only exposure does NOT reduce finding severity.** A hardcoded API key in an internal service is still CRITICAL.

---

## References

- [OWASP Top 10 (2021)](https://owasp.org/Top10/)
- [Bandit Documentation](https://bandit.readthedocs.io/)
- [Ruff Security Rules (S)](https://docs.astral.sh/ruff/rules/#flake8-bandit-s)
- [Ruff Bugbear Rules (B)](https://docs.astral.sh/ruff/rules/#flake8-bugbear-b)
- [pip-audit Documentation](https://github.com/pypa/pip-audit)
