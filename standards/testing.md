# Testing Standard

All projects must use pytest with strict marker discipline. Tests without markers do not run. There are no exceptions based on project age — if a code review finds a project not in compliance, it is flagged as HIGH severity.

## Purpose

- Ensure consistent test structure across all projects
- Enforce separation of unit and integration tests
- Guarantee coverage thresholds are met independently for each test type
- Standardize mocking libraries to reduce dependency sprawl

---

## Framework

**pytest** is mandatory for all Python projects. No other test runner is permitted.

---

## Markers

Every test function MUST carry at least one of these markers:

| Marker | Meaning |
|--------|---------|
| `@pytest.mark.unit` | Unit test — no external service contact |
| `@pytest.mark.integration` | Integration test — may contact external services |

### Rules

1. **Bare `pytest` runs nothing.** The `addopts` config includes `-m ""` (empty marker expression), which selects 0 tests. You must explicitly pass `-m unit`, `-m integration`, or `-m "unit or integration"`.
2. **Group markers are additional, not replacements.** A test may carry `@pytest.mark.db` or `@pytest.mark.auth` for selective filtering, but these do not replace `unit` or `integration`. Every test must have one of the two primary markers.
3. **Multiple markers are fine.** A test can be `@pytest.mark.unit` + `@pytest.mark.db`.

### Registering Markers

All markers must be registered in `conftest.py` at the project root to avoid warnings and to serve as documentation:

```python
def pytest_configure(config):
    config.addinivalue_line("markers", "unit: Unit tests — no external service contact")
    config.addinivalue_line("markers", "integration: Integration tests — may contact services")
    config.addinivalue_line("markers", "db: Tests involving database operations")
    config.addinivalue_line("markers", "auth: Tests involving authentication")
```

Add group markers as needed for your project. The `unit` and `integration` markers are mandatory.

---

## Unit Tests

Tests marked `@pytest.mark.unit`:

- **Must never contact an external service** — no HTTP calls, no database connections, no file system outside of tmp
- **All external dependencies must be mocked** using approved libraries (see below)
- Should be fast — the full unit suite should complete in seconds, not minutes
- Test one behavior per test function

---

## Integration Tests

Tests marked `@pytest.mark.integration`:

- **May contact external services** — databases, APIs, message queues
- **Bring your own data** — the test harness is responsible for creating all test data
- **Always clean up** — cleanup must run even on test failure; use fixtures with `yield` and teardown, or `try/finally` patterns
- Never assume pre-existing state in external services
- Never leave behind test data that could affect other tests or environments

### Bring-Your-Own-Data Pattern

```python
@pytest.fixture
def sample_user(db_connection):
    """Create a test user, yield it, then delete it."""
    user = db_connection.execute(
        "INSERT INTO users (name, email) VALUES (%s, %s) RETURNING *",
        ("Test User", "test@example.com"),
    ).fetchone()
    yield user
    db_connection.execute("DELETE FROM users WHERE id = %s", (user["id"],))
    db_connection.commit()
```

---

## Coverage

| Metric | Threshold |
|--------|-----------|
| Project-wide | 85% minimum |
| Unit tests alone | 85% minimum |
| Integration tests alone | 85% minimum |

Unit and integration coverage are measured independently. A project cannot rely solely on integration tests to meet the coverage bar (or vice versa).

### Running Coverage

```bash
# Unit test coverage
pytest -m unit --cov=src --cov-report=term-missing --cov-fail-under=85

# Integration test coverage
pytest -m integration --cov=src --cov-report=term-missing --cov-fail-under=85

# Combined coverage
pytest -m "unit or integration" --cov=src --cov-report=term-missing --cov-fail-under=85
```

---

## Approved Mocking Libraries

| Library | Purpose | Required? |
|---------|---------|-----------|
| **pytest-mock** | General-purpose mocking via `mocker` fixture | Yes — all projects |
| **responses** | HTTP mocking for `requests`-based projects | When using `requests` |
| **respx** | HTTP mocking for `httpx`-based projects | When using `httpx` |
| **pytest-httpserver** | Local HTTP server for complex HTTP testing | Optional |
| **pytest-postgresql** | Disposable Postgres instances for integration tests | When using PostgreSQL |

**pytest-mock** is required in every project. The others are used as needed based on the project's dependencies.

Do not introduce mocking libraries outside this list without updating this standard.

---

## Project Configuration

### pyproject.toml

```toml
[tool.pytest.ini_options]
addopts = "-m ''"
markers = [
    "unit: Unit tests — no external service contact",
    "integration: Integration tests — may contact services",
    "db: Tests involving database operations",
    "auth: Tests involving authentication",
]
filterwarnings = [
    "error",
]

[tool.coverage.run]
source = ["src"]
branch = true

[tool.coverage.report]
fail_under = 85
show_missing = true
exclude_lines = [
    "pragma: no cover",
    "if TYPE_CHECKING:",
    "if __name__ == .__main__.",
]
```

### conftest.py

```python
import pytest


def pytest_configure(config):
    config.addinivalue_line("markers", "unit: Unit tests — no external service contact")
    config.addinivalue_line("markers", "integration: Integration tests — may contact services")
    config.addinivalue_line("markers", "db: Tests involving database operations")
    config.addinivalue_line("markers", "auth: Tests involving authentication")
```

---

## Observability in Tests

Projects using `fbnapps-logging` should verify logging is configured at startup. The library ships with its own tests — projects only need to confirm integration.

**Do:**
- Use `cache_logger_on_first_use=False` in dedicated logging tests so configuration changes take effect between tests
- Verify your app's startup path calls `configure_logging()` or `configure_observability()`
- See the example test in the [observability standard](/srv/dev/tools/dev-toolkit/standards/observability.md#example-project-test) for the pattern

**Don't:**
- Reconfigure structlog globally in `conftest.py` — this breaks the library's processor chain for all tests
- Mock the logging library itself unless you're specifically testing log output
- Write tests that assert on specific log field names — that's the library's responsibility, not yours

---

## Anti-Patterns

Code review will flag these as issues:

- **Tests without markers** — every test must have `@pytest.mark.unit` or `@pytest.mark.integration`
- **Unit tests that make network calls** — if a unit test contacts an external service, it's an integration test
- **Integration tests that don't clean up** — leftover test data causes flaky tests and cross-contamination
- **Mocking internal code in integration tests** — integration tests should exercise real code paths; mock only at the boundary (external services that aren't under test)
- **Using unittest.mock directly** — use `pytest-mock`'s `mocker` fixture instead for consistency and better failure messages
- **Coverage holes in critical paths** — error handlers, retry logic, and auth checks must be covered
- **Tests that depend on execution order** — each test must be independently runnable
- **Shared mutable state between tests** — use fixtures, not module-level variables

---

## CI

> **TODO:** CI integration strategy is not yet defined. When implemented, this section will cover:
> - When unit tests run (every push)
> - When integration tests run (merge to main, nightly)
> - Coverage reporting and gating
> - Test result artifacts

---

## Example Tests

### Unit Test

```python
import pytest

from myproject.services.user import UserService


@pytest.mark.unit
class TestUserService:
    def test_validate_email_accepts_valid(self, mocker):
        # No external calls — pure logic test
        service = UserService()
        assert service.validate_email("user@example.com") is True

    def test_validate_email_rejects_invalid(self, mocker):
        service = UserService()
        assert service.validate_email("not-an-email") is False

    def test_create_user_calls_repository(self, mocker):
        mock_repo = mocker.Mock()
        service = UserService(repo=mock_repo)

        service.create_user("alice", "alice@example.com")

        mock_repo.save.assert_called_once()
        saved_user = mock_repo.save.call_args[0][0]
        assert saved_user.name == "alice"
        assert saved_user.email == "alice@example.com"
```

### Integration Test

```python
import pytest


@pytest.mark.integration
@pytest.mark.db
class TestUserRepository:
    @pytest.fixture(autouse=True)
    def setup_user(self, db_connection):
        """Create test data, yield, then clean up."""
        self.conn = db_connection
        self.conn.execute(
            "INSERT INTO users (id, name, email) VALUES (%s, %s, %s)",
            (9999, "Test User", "test@example.com"),
        )
        self.conn.commit()
        yield
        self.conn.execute("DELETE FROM users WHERE id = %s", (9999,))
        self.conn.commit()

    def test_find_user_by_id(self, user_repo):
        user = user_repo.find_by_id(9999)
        assert user is not None
        assert user.name == "Test User"

    def test_find_nonexistent_user_returns_none(self, user_repo):
        user = user_repo.find_by_id(0)
        assert user is None
```

---

## Migration Guide

### Adding Testing to an Existing Project

1. **Install dependencies:**
   ```bash
   pip install pytest pytest-mock pytest-cov
   ```

2. **Add pytest config to `pyproject.toml`** — copy the `[tool.pytest.ini_options]` and `[tool.coverage.*]` sections from the Project Configuration section above.

3. **Create `conftest.py`** at the project root with marker registration.

4. **Mark all existing tests** — add `@pytest.mark.unit` or `@pytest.mark.integration` to every test. If unmarked tests exist, they will not run under the standard config.

5. **Verify nothing runs bare:**
   ```bash
   pytest  # Should show 0 selected
   pytest -m unit  # Should run unit tests
   pytest -m integration  # Should run integration tests
   ```

6. **Add coverage measurement:**
   ```bash
   pytest -m unit --cov=src --cov-report=term-missing
   ```

---

## References

- Template files: `/srv/dev/tools/dev-toolkit/templates/testing/python-pytest/`
- pytest documentation: https://docs.pytest.org/
- pytest-mock documentation: https://pytest-mock.readthedocs.io/
- pytest-cov documentation: https://pytest-cov.readthedocs.io/