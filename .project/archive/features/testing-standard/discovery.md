# Project Discovery

**Date:** 2026-03-16
**Status:** complete

## The Idea

Dev-toolkit has no testing standard. Projects need consistent testing practices — framework choice, marker discipline, coverage thresholds, and approved mocking libraries — so testing isn't a hodgepodge across projects.

## What We're Building

A standards document (`standards/testing.md`) that defines how all dev-toolkit projects should structure and run tests.

## Project Type

standard-document

## Key Requirements

### Framework
- pytest is mandatory for all projects

### Markers
- Every test MUST carry at least one marker: `unit` or `integration`
- Group markers (`db`, `authentication`, etc.) are additional — they do not replace `unit`/`integration`
- A test can have multiple markers (e.g., `@pytest.mark.unit` + `@pytest.mark.db`)
- Running bare `pytest` with no `-m` flag selects nothing (0 selected / N deselected)

### Unit Tests
- Marked `@pytest.mark.unit`
- Must never contact an external service — all external dependencies must be mocked

### Integration Tests
- Marked `@pytest.mark.integration`
- May contact external services
- "Bring your own data" — the test harness is responsible for creating test data and cleaning it up
- Cleanup must run even on test failure (use fixtures with teardown/finally patterns)

### Coverage
- 85% minimum at the project level
- Unit tests and integration tests are measured independently — each must hit 85% on its own

### Approved Mocking Libraries
- **pytest-mock** — general-purpose mocking (required in all projects)
- **responses** — HTTP mocking for `requests`-based projects
- **respx** — HTTP mocking for `httpx`-based projects
- **pytest-httpserver** — local HTTP server for complex HTTP testing scenarios
- **pytest-postgresql** — disposable Postgres instances for integration tests

### CI
- TODO — CI integration strategy not yet defined

## Users/Audience

All dev-toolkit managed projects and their developers.

## Success Criteria

- `standards/testing.md` exists with clear, actionable rules
- Projects can reference the standard for consistent test setup
- `/upgrade-toolkit` and `/code-review` can check compliance against it

## Technical Preferences

- Language/Framework: Python / pytest
- No AWS-specific tooling needed
- Postgres is the database (no mocking lib — use real disposable instances via pytest-postgresql)

## Open Questions

- CI strategy: when do unit vs integration tests run? (marked TODO for now)
- Should `dev init` scaffold a `conftest.py` with marker registration and the default pytest config?
- Should `pyproject.toml` seed include pytest marker config?

## Next Steps

Run /planning to create implementation plan.
