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
