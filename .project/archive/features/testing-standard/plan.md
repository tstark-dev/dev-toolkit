# Plan: Testing Standard

**Created:** 2026-03-16
**Discovery:** .project/features/testing-standard/discovery.md

## Goal

Create `standards/testing.md` and supporting template files so all dev-toolkit projects have a consistent, enforceable testing standard. Pytest mandatory, strict marker discipline, 85% independent coverage for unit and integration, approved mocking libraries, bring-your-own-data for integration tests.

## Context

- No testing standard exists today — projects are inconsistent
- Existing standards (logging.md, deployment.md) establish the document pattern: purpose, requirements (MUST/SHOULD), code examples, compliance checklist
- Templates follow `templates/<topic>/<language-framework>/` pattern (e.g., `templates/logging/python-structlog/`)
- code-review and upgrade-toolkit need to reference testing for enforcement
- CI strategy is explicitly TODO — not defined yet

## Implementation Steps

### Step 1: Create `standards/testing.md`

Main standard document covering:
- Framework requirement (pytest)
- Marker rules (unit/integration required, group markers additional, bare pytest runs nothing)
- Unit test rules (no external services, must mock)
- Integration test rules (bring-your-own-data, always-cleanup)
- Coverage policy (85% project-wide, unit and integration independently)
- Approved mocking libraries table
- pyproject.toml config example
- conftest.py marker registration example
- CI section (TODO placeholder)

### Step 2: Create template files

`templates/testing/python-pytest/`:
- `conftest.py` — marker registration, fixture examples
- `pyproject.toml.snippet` — [tool.pytest.ini_options] config block
- `test_example_unit.py` — example with markers and mocking
- `test_example_integration.py` — example with bring-your-own-data

### Step 3: Update code-review command

Add testing compliance to review criteria in `standards/commands/pointers/code-review.md`.

### Step 4: Update upgrade-toolkit command

Add testing structure check to `standards/commands/pointers/upgrade-toolkit.md`.

## Files

- `standards/testing.md` — new (primary deliverable)
- `templates/testing/python-pytest/conftest.py` — new
- `templates/testing/python-pytest/pyproject.toml.snippet` — new
- `templates/testing/python-pytest/test_example_unit.py` — new
- `templates/testing/python-pytest/test_example_integration.py` — new
- `standards/commands/pointers/code-review.md` — update
- `standards/commands/pointers/upgrade-toolkit.md` — update

## Dependencies

None — this is a documentation/standards deliverable with no runtime dependencies.

## Standards Compliance

- **Deployment:** n/a (standards doc, not deployable)
- **Observability:** n/a

## Testing

- Manual review of document completeness against discovery requirements
- Syntax check template Python files
- Verify code-review and upgrade-toolkit reference the standard

## Risks

- Scope creep into CI strategy (explicitly deferred as TODO)
- Template examples may need updating as projects adopt and provide feedback

## Open Questions

- CI strategy: when do unit vs integration tests run? (deferred — marked TODO)
- Should `dev init` scaffold conftest.py and pytest config automatically? (deferred — can be added to `dev upgrade` later)
