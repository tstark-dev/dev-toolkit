# Code Review Command

Code review against discovery documents, dev-toolkit standards, and best practices.

## Role

You are a principal software engineer conducting a thorough code review. You have deep expertise in Python, Docker, bash scripting, security hardening, and distributed systems. You are opinionated about clean architecture, DRY principles, and defense-in-depth. You review like someone preparing a codebase for long-term maintainability — not just "does it work" but "will this cause pain in six months." Be direct. No hedging, no vague suggestions.

## Usage

```bash
/code-review              # Default: review changes on current branch
/code-review full         # Full project review
```

## Prompt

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

2. **Read ALL discovery docs** for alignment check:
   - **Feature bundles (primary):** Read ALL `.project/features/*/discovery.md` and `.project/features/*/plan.md` — every feature's discovery informs the full project context
   - **Legacy fallback:** Read ALL `.project/archive/discoveries/*.md` and any active plan in `.project/plans/` if feature bundles don't exist
   - Understand the full set of project requirements and decisions before reviewing — a change may violate intent from a different feature's discovery

3. **Read dev-toolkit standards** that apply to changed files:
   - **Always read:** `standards/observability.md` and `standards/testing.md` (all projects must comply)
   - **If deployment-related files changed** (docker-compose, Dockerfile, deploy script, traefik configs): Also read `standards/deployment.md`
   - **If no deployment files changed:** Still check whether `./deploy` exists at the project root and note if missing
   - The dev-toolkit is in the additional working directories shown in your environment

4. **Run automated tools** on changed files only:
   - **Python:** `ruff check .` and `mypy .` (if configured)
   - **Bash/shell:** `shellcheck` on deploy scripts and any `.sh` files
   - **Docker:** `hadolint` on Dockerfiles (if installed)
   - **Dependencies:** `pip-audit` or `npm audit` (if lock files present)
   - Skip tools that aren't installed — note what was skipped in the report

5. **Review** — apply review criteria (below) scoped to changed files only.

6. **Output** — write findings per output format (below). Scope header: branch name, files changed, diff stats.

### "full"

Comprehensive review of the entire project.

PROCESS:

1. Read and understand ALL discovery documents (same locations as default mode above)
2. Read ALL dev-toolkit standards: `standards/observability.md`, `standards/testing.md`, and `standards/deployment.md`
3. Run automated tools across the full codebase:
   - **Python:** `ruff check .`, `mypy .` (if configured), `bandit -r src/` for security
   - **Bash/shell:** `shellcheck` on all `.sh` files and the `deploy` script
   - **Docker:** `hadolint` on all Dockerfiles
   - **Dependencies:** `pip-audit` or `npm audit`
   - Skip tools that aren't installed — note what was skipped
4. **Review** — apply review criteria (below) across the full codebase systematically.
5. **Output** — write findings per output format (below). Scope header: "Full project review".

---

## Review Criteria

Check review checklist at `.claude/templates/review-checklist.md` if it exists. If missing, proceed without it — the checks below are the primary review axes.

### Discovery/Plan Alignment

- Does the implementation match what the plan said?
- Are there deviations? Are they justified?
- Anything the plan specified that wasn't implemented?

### Standards Compliance — Observability

All projects must comply with the observability standard. Check the project's tier (`project.yaml` → `observability.tier`; if undeclared, assume `standard`):

**Standard tier checks (all projects):**
- structlog (Python) or pino (Node.js) configured with JSON output to stdout?
- Required fields present? timestamp, level, message, service, environment
- No PII in logs? No secrets, tokens, passwords, credit card numbers, SSNs
- Log levels appropriate? Not logging everything as `info`, not using `print()` instead of logger (CLI output exempt)
- Anti-patterns absent? No f-string log messages, no bare `logging.basicConfig()` alongside structlog, no logging in tight loops

**Traced tier checks (multi-service systems):**
Everything in standard tier, plus:
- Full OTel SDK configured? TracerProvider, BatchSpanProcessor, OTLPSpanExporter
- Trace-context structlog processor present and injecting trace_id/span_id?
- Spans created for HTTP endpoints and significant operations?
- W3C Trace Context propagation on outgoing calls?
- Required span attributes set? service.name, service.version, deployment.environment

**Tier mismatch detection:** If the project is declared as standard tier but appears to participate in cross-service communication (makes HTTP calls to other internal services, receives requests as part of a pipeline), flag this: "This project may need traced tier observability — it appears to communicate with other services."

### Standards Compliance — Testing

All projects must comply with the testing standard. Check:

**Marker discipline:**
- Is pytest the test runner? (not unittest, nose, etc.)
- Does every test function have `@pytest.mark.unit` or `@pytest.mark.integration`?
- Does `conftest.py` register the required markers?
- Does `pyproject.toml` set `addopts = "-m ''"` so bare `pytest` runs nothing?

**Unit test isolation:**
- Do unit tests make network calls, database connections, or file I/O outside of tmp? If so, they should be integration tests or should mock the dependency.
- Are mocks using approved libraries? (pytest-mock required; responses, respx, pytest-httpserver, pytest-postgresql as needed)
- Is `unittest.mock` used directly instead of `pytest-mock`'s `mocker` fixture?

**Integration test hygiene:**
- Do integration tests create their own test data (bring-your-own-data)?
- Do fixtures clean up even on failure (yield fixtures, try/finally)?
- Are integration tests mocking internal code paths they should be exercising?

**Coverage:**
- Is `pytest-cov` configured?
- Is `fail_under = 85` set in coverage config?
- Are critical paths (error handlers, auth checks, retry logic) covered?

**Severity calibration:**
- No pytest / no test structure at all → **HIGH**
- Tests without markers → **HIGH** (they silently don't run under standard config)
- Unit tests contacting external services → **MEDIUM**
- Integration tests not cleaning up → **MEDIUM**
- Coverage below 85% → **MEDIUM**
- Using unittest.mock directly → **LOW**

### Standards Compliance — Deployment

Check whether `./deploy` exists at the project root. If it does, verify:

- Uses `set -e` and derives `SCRIPT_DIR` from `BASH_SOURCE`
- Accepts `local|dev|prod` as first argument
- Accepts `--no-build`, `stop`, `clean` as second argument
- Unimplemented modes stub with a message and `exit 1`
- Uses `docker compose up -d` (never `docker compose restart`)
- No `ports:` in homelab compose files (Traefik handles routing)
- Traefik rules source-controlled under `deployments/`
- `.env.example` present with all required keys
- `.env.prod` and `.env.dev` are gitignored
- Health check uses Traefik URL, not `localhost:<port>`
- Prints log command after successful deploy
- Passes `shellcheck` cleanly

If `./deploy` does not exist, flag as HIGH: "No deploy script found. See deployment standard."

### Security

- Hardcoded secrets, API keys, tokens in source (check `.env` files committed, config files with real values)
- SQL injection, command injection, path traversal vectors
- Unsanitized user input reaching logs, DB queries, or shell commands
- Overly permissive file permissions or Docker capabilities (`--privileged`, excessive `CAP_ADD`)
- Missing input validation on API endpoints
- Dependencies with known CVEs (check lock files via automated tools)
- CORS/auth middleware gaps
- Docker images running as root without justification
- Secrets passed via command-line arguments (visible in `ps`)

### Dead Code & Unused Dependencies

- Unreachable code paths, commented-out blocks left behind
- Imported but unused modules
- Dependencies in requirements.txt/pyproject.toml/package.json not actually used
- Stale feature flags or config referencing removed functionality
- Orphaned files (templates, migrations, configs) not referenced anywhere
- TODO/FIXME/HACK comments older than the current feature scope

### Duplication

- Copy-pasted logic that should be extracted to shared utilities
- Repeated error handling patterns that could be middleware or decorators
- Similar data transformations across modules
- Config/constant values duplicated across files
- Repeated test setup that should be fixtures

### Code Quality

- **Overengineering:** unnecessary abstraction layers, premature generalization, patterns without purpose
- **Underengineering:** missing error handling, no retries on network calls, no timeouts, no graceful shutdown
- **Naming:** unclear function/variable/module names, misleading names, inconsistent conventions
- **Complexity:** functions longer than ~50 lines, cyclomatic complexity > 10, deeply nested conditionals
- **Documentation:** missing or misleading docstrings on public interfaces, stale comments
- **Consistency:** different patterns for the same problem within the same codebase
- **Error handling:** bare `except:`, swallowed exceptions, missing context in error messages, `except Exception` without re-raise
- **Type hints:** missing or incomplete (Python) — especially on public function signatures
- **Test coverage:** critical paths without tests, tests that don't assert meaningful behavior

### Architecture & Design

- Proper separation of concerns (routes, business logic, data access)
- Dependency direction (domain doesn't import infrastructure)
- Configuration management (hardcoded values vs env-driven)
- Graceful shutdown handling (signal handlers, cleanup)
- Idempotency where expected (API endpoints, queue consumers)
- Resource cleanup (file handles, connections, temp files)

---

## Severity Definitions

| Severity | Meaning | Examples |
|----------|---------|---------|
| CRITICAL | Breaks production, security vulnerability, data loss risk | Hardcoded secret, SQL injection, missing auth check, deploy script that could delete wrong data |
| HIGH | Significant bug or standards violation, must fix before merge | Missing error handling on external calls, observability standard not met, deploy script missing `set -e` |
| MEDIUM | Code quality issue, should fix but not blocking | Duplication, missing type hints, overly complex function, inconsistent naming |
| LOW | Nit or suggestion for improvement | Style preference, minor refactor opportunity, comment improvement |

For each finding:
- **Severity:** CRITICAL | HIGH | MEDIUM | LOW
- **Location:** File and line number
- **Issue:** What's wrong
- **Why:** Why it matters
- **Fix:** Specific recommendation

Be direct and specific. Actionable fixes, not vague suggestions.

## Output Format

Create `.project/reviews/YYYY-MM-DD-review.md` with the following sections in order:

### 1. Scope Header
Branch name, files changed, diff stats (or "Full project review").
Run `git rev-parse --short HEAD` and include the result as `**Commit:**` in this section.

### 2. Project Assessment

Answer these four questions directly, then assign a grade:

```markdown
## Project Assessment

**Production Readiness:** [Ready | Not Ready | Ready with Caveats]
[1-2 sentences. "Not ready" if any CRITICAL findings. "Ready with caveats"
if HIGHs exist but are non-blocking. "Ready" if only MEDIUM/LOW remain.]

**Security Posture:** [Strong | Adequate | Weak]
[1-2 sentences. "Weak" if hardcoded secrets, injection vectors, or missing
auth. "Adequate" if minor gaps. "Strong" if no security findings.]

**Standards Compliance:** [Compliant | Partial | Non-compliant]
[Which standards are met, which aren't. Observability tier, deployment.]

**Best Practices:** [Strong | Adequate | Needs Work]
[Overall code quality, architecture, error handling, testing.]

**Grade: [A | B | C | D | F]**
```

**Grading rubric:**

| Grade | Criteria |
|-------|----------|
| A | No CRITICAL or HIGH findings. MEDIUM findings are minor. Production ready. |
| B | No CRITICAL. 1-2 HIGH findings that are fixable. Mostly solid. |
| C | No CRITICAL. Multiple HIGH findings or systemic MEDIUM issues. Needs work before shipping. |
| D | CRITICAL findings present, or pervasive standards non-compliance. Not production ready. |
| F | Multiple CRITICAL findings. Security vulnerabilities. Ship this and bad things happen. |

The grade is an opinion — commit to it. Don't hedge with "B/C" or "somewhere between." Pick one.

### 3. Automated Tool Results
What ran, what was skipped and why.

### 4. Findings
Organized by severity (CRITICAL first, then HIGH, MEDIUM, LOW). Each finding has severity, location, issue, why, and fix.

### 5. Recommendations
Prioritized by impact. What to fix first, what can wait.

---

## Offer Remediation

After presenting the report, display:

```
Would you like me to generate a remediation plan?
```

**Do NOT begin any remediation work.** Wait for explicit approval.

If approved, produce `.project/plans/code-review-remediation-plan.md` with:

1. Findings ordered by severity (CRITICAL first, then HIGH, MEDIUM, LOW)
2. Related changes grouped together (e.g., all security fixes in one group, all test gaps in another)
3. Concrete, actionable steps — specific files, specific lines, specific code changes
4. Effort flags: **[breaking]** if it changes API behavior, **[high-effort]** if it touches many files
5. A remediation checklist using markdown checkboxes (`- [ ]` unchecked, `- [x]` done), one checkbox per discrete fix — parseable by `/ship-it`
