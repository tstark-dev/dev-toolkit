# Structured Logging Schema

Single source of truth for the log field schema enforced by `fbnapps-logging`. Commands that generate or audit log statements should reference this document for field placement rules and the namespaced context pattern.

**Library source:** `/srv/dev/tools/fbnapps-logging/src/fbnapps_logging/_schema.py`

---

## Field Categories

The library's `enforce_schema` processor checks every field against the known schema before rendering:

- **Known fields** → stay at the top level of the log entry
- **Unknown fields** → moved into a `context` sub-dict

### Required Fields (auto-injected, never set manually)

| Field | Type | Description |
|-------|------|-------------|
| `timestamp` | string | ISO 8601 UTC with microseconds |
| `level` | string | Log level (lowercase) |
| `event` | string | Human-readable log message |
| `service` | string | Service name (from configure call) |
| `environment` | string | Deployment environment |

### Auto-Injected Context Fields

| Field | Type | When Present |
|-------|------|--------------|
| `logger` | string | Always (from `get_logger()` call) |
| `trace_id` | string | When OTel context exists |
| `span_id` | string | When OTel context exists |

### Optional Field Groups

Fields from these groups stay at the top level. Any field not in a group is pushed to `context`.

- **HTTP** — `method`, `path`, `status_code`, `duration_ms`, `remote_addr`
- **User** — `user_id`, `account_id`, `session_id`
- **Performance** — `duration_ms`, `memory_mb`, `query_count`
- **Error** — `error`, `error_type`, `stack_trace`
- **Task** — `task_id`, `task_name`, `queue`, `attempt`

---

## Pydantic Log Schema Model — MANDATORY

**Every application that uses structured logging MUST define a Pydantic model for its log schema.** No exceptions. This is not optional, not "nice to have," not "we'll get to it later." If the app logs structured data, it has a Pydantic model that declares every context field it uses. Period.

This document describes the field layout and namespacing rules. The Pydantic model is how your app **enforces** them. Without a model, context fields are ad-hoc strings scattered across your codebase with zero validation — typos silently break Alloy extraction, fields drift between modules, and nobody knows what the app actually logs until they grep for it.

### What the Model Declares

The model defines the app's **context namespace schema** — every field that will appear under the app's namespace key in `context`. Example:

```python
from pydantic import BaseModel

class FinSyncLogContext(BaseModel):
    """Schema for all finsync.* context fields in log output."""
    status: str
    synced: str | None = None
    provider: str | None = None
    accounts_processed: int | None = None
    error_detail: str | None = None
```

Usage:

```python
ctx = FinSyncLogContext(status="partial", synced="simplefin, teller")
log.info("Sync complete", finsync=ctx.model_dump(exclude_none=True))
```

### Rules

1. **One model per app** — defines the complete set of context fields the app uses
2. **All context fields must be in the model** — if it's not in the model, it doesn't get logged as context
3. **Use the model when logging** — call `.model_dump()` to produce the namespace dict, not hand-constructed dicts
4. **Keep the model in a discoverable location** — `<app>/log_schema.py` or `<app>/models/log_schema.py`
5. **The model IS the documentation** — field names, types, optionality, and descriptions are all in one place

### Why This Exists

Without a Pydantic model:
- Context fields are scattered strings with no validation — typos are silent
- No single place to see what the app logs — you have to grep every log statement
- Alloy pipeline declarations and actual log output drift apart with no detection
- New developers have no idea what fields exist or what types they expect

With a Pydantic model:
- Fields are validated at log time — typos blow up immediately
- The model is the single source of truth for the app's log schema
- Alloy pipeline declarations can be verified against the model
- Audit commands can check model completeness programmatically

---

## Namespaced Context Pattern

App-specific structured data MUST use the app name as a namespace key. The schema enforcement processor places the entire object under `context`, producing a nested structure that the Alloy ingestion pipeline can extract as structured metadata.

### Correct — namespaced dict

```python
log.info("Sync complete", finsync={"status": "partial", "synced": "simplefin, teller"})
```

Produces:

```json
{
  "event": "Sync complete",
  "service": "financial_sync",
  "level": "info",
  "context": {
    "finsync": {
      "status": "partial",
      "synced": "simplefin, teller"
    }
  }
}
```

These nested fields become `context.finsync.status` and `context.finsync.synced` in the log body. When declared in the app's Alloy pipeline (`stage.json` with `context.finsync.status` expressions), they are extracted as structured metadata and become directly queryable in Grafana without `| json` parsing.

### Incorrect — flat kwargs

```python
log.info("Sync complete", status="partial", synced="simplefin, teller")
```

Produces:

```json
{
  "event": "Sync complete",
  "service": "financial_sync",
  "level": "info",
  "context": {
    "status": "partial",
    "synced": "simplefin, teller"
  }
}
```

These flat fields land at `context.status` and `context.synced` — **not** under an app namespace. Alloy pipelines declare extractions as `context.<app>.<field>`, so flat context fields are invisible to structured metadata extraction and cannot be queried without `| json` parsing.

### Why This Matters

The Alloy ingestion pipeline (see `/srv/homelab/monitoring/data/alloy/config.alloy`) extracts context fields using dot-path expressions like `context.finsync.status`. This only works when the log output has the nested structure. Flat context fields silently break the extraction — no error, no warning, just missing metadata in Grafana.

---

## Adding New Fields

If a field is used consistently across multiple projects and queried on in Loki:

1. Add the field to the appropriate group in `fbnapps_logging/_schema.py` (or create a new group)
2. Bump the library version
3. Update consuming projects

This is intentional friction — the schema grows deliberately, not accidentally.
