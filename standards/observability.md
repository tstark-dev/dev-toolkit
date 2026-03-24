# Observability Standard

All projects must implement structured logging. Multi-service systems must also implement distributed tracing. There are no exceptions based on project age — if a code review finds a project not in compliance, it is flagged as HIGH severity with a recommendation to migrate.

## Purpose

- Enable log aggregation across services in Grafana Loki
- Enable distributed tracing across services in Grafana Tempo
- Correlate logs and traces via trace ID for end-to-end debugging
- Provide consistent queryable fields for debugging and monitoring
- Maintain compatibility with industry standards (OpenTelemetry, W3C Trace Context)

## Infrastructure

| Service | URL | Purpose |
|---------|-----|---------|
| Loki | https://loki.local.fbnapps.com | Log aggregation |
| Tempo | https://tempo.local.fbnapps.com | Distributed tracing |
| Grafana | https://grafana.local.fbnapps.com | Visualization |

All services run on m13 (aiws) as Docker containers. For pipeline architecture details (Alloy configuration, Loki behaviors, Grafana query patterns), see the [homelab architecture docs](/srv/homelab/docs/architecture.md).

---

## Implementation Library

All projects use the shared `fbnapps-logging` library for logging and observability configuration. Projects do not configure structlog directly — the library owns the processor chain, field schema, and renderer selection.

**Location:** `/srv/dev/tools/fbnapps-logging`

**Installation:**

```bash
# Standard tier (all projects)
pip install git+file:///srv/dev/tools/fbnapps-logging

# Standard tier + passive trace-readiness (recommended)
pip install "git+file:///srv/dev/tools/fbnapps-logging#egg=fbnapps-logging[trace-ready]"

# Traced tier (multi-service systems)
pip install "git+file:///srv/dev/tools/fbnapps-logging#egg=fbnapps-logging[traced]"
```

For Docker builds, see the [Deployment Standard](deployment.md#shared-library-handling-in-docker-builds).

---

## Compliance Tiers

### Standard — Structured Logging (all projects)

All projects MUST:

1. Install `fbnapps-logging`
2. Call `configure_logging()` at application startup
3. Use `get_logger()` for all logging
4. Follow the field schema (see Field Schema section)
5. Follow anti-patterns rules (see Anti-Patterns section)
6. Sanitize PII/secrets before logging
7. Log all error responses — HTTP services must ensure every 4xx/5xx response produces a structured log entry, whether from application code, exception handlers, or framework middleware

```python
from fbnapps_logging import configure_logging, get_logger

# At app startup (once)
configure_logging(service_name="spending-sentinel")

# Per module
log = get_logger(__name__)
log.info("Transaction processed", duration_ms=42.5, user_id="abc")
```

The library handles: structlog configuration, required field injection, timestamp formatting, dev/console vs prod/JSON renderer selection, and schema enforcement.

**Optional but recommended:** Install with `[trace-ready]` extras. This adds the trace context processor that injects `trace_id`/`span_id` when an OTel context exists — zero cost if no context is present. Makes the project passively trace-ready if it's ever called from a traced system.

### Traced — Distributed Tracing (multi-service systems)

Projects that are part of a multi-service request pipeline MUST also:

1. Install `fbnapps-logging[traced]`
2. Call `configure_observability()` instead of `configure_logging()`
3. Use `get_tracer()` for custom span creation
4. Set OTEL environment variables in deployment config
5. Declare `observability.tier: traced` in `project.yaml`

```python
from fbnapps_logging import configure_observability, get_logger, get_tracer

# At app startup (once) — do NOT also call configure_logging()
configure_observability(service_name="pao", version="1.2.0")

# Per module
log = get_logger(__name__)
tracer = get_tracer(__name__)

# Logs automatically include trace_id and span_id
log.info("Request received", path="/command")

# Create custom spans for significant operations
with tracer.start_as_current_span("process_audio") as span:
    span.set_attribute("audio.size_bytes", len(audio_data))
    result = transcribe(audio_data)
    span.set_attribute("transcript.length", len(result))
    log.info("Audio transcribed", duration_ms=150)
```

`configure_observability()` handles: everything `configure_logging()` does, plus OpenTelemetry TracerProvider setup, OTLP export to Tempo, and auto-instrumentation of FastAPI and httpx.

A project qualifies for the traced tier when requests to or from it cross service boundaries as part of normal operation. Examples: PAO orchestrator, STT relay, HA command processor, foundry relay. Counter-examples: standalone web apps, dashboards, CLI tools, static sites.

The project's `project.yaml` should declare its tier:

```yaml
observability:
  tier: standard   # or traced
```

If undeclared, code review assumes standard and flags if the project appears to participate in cross-service communication without tracing.

### Why traced isn't universal

Tracing solves one specific problem: understanding requests that cross service boundaries. For PAO, a voice command touches the audio edge node, orchestrator, faster-whisper, vLLM, Kokoro TTS, and Home Assistant — tracing gives a single waterfall view. For a standalone service, structured logs with a request ID tell the full story. Adding OTel SDK, Tempo exporter, span instrumentation, and framework-specific packages to every project would be pure overhead for zero debugging benefit.

The optional trace-ready processor on standard tier projects is the bridge: if a standalone service later gets pulled into a traced pipeline, or starts receiving requests from a traced system, the trace context flows through automatically with no code changes.

---

## Field Schema

The library enforces a fixed field schema. Fields fall into three categories, plus a namespaced context pattern for app-specific data:

### Required Fields (auto-injected, never set manually)

| Field | Type | Description | Example |
|-------|------|-------------|---------|
| `timestamp` | string | ISO 8601 UTC with microseconds | `"2026-01-25T15:42:00.123456Z"` |
| `level` | string | Log level (lowercase) | `"debug"`, `"info"`, `"warning"`, `"error"`, `"critical"` |
| `event` | string | Human-readable log message | `"Request completed"` |
| `service` | string | Service name (from configure call) | `"pao"`, `"financial_sync"` |
| `environment` | string | Deployment environment | `"dev"`, `"prod"` |

These are injected by the library's processor chain. Projects never set these directly.

### Auto-Injected Context Fields

| Field | Type | Description | When Present |
|-------|------|-------------|--------------|
| `logger` | string | Module/logger name | Always (from `get_logger()` call) |
| `trace_id` | string | OpenTelemetry trace ID (32 hex chars) | When OTel context exists |
| `span_id` | string | OpenTelemetry span ID (16 hex chars) | When OTel context exists |

### Optional Field Groups

Projects use fields from these named groups. Any field from these groups stays at the top level of the log entry. Fields NOT in any group are pushed into a `context` sub-dict by the schema enforcement processor.

**HTTP** — `method`, `path`, `status_code`, `duration_ms`, `remote_addr`

**User** — `user_id`, `account_id`, `session_id`

**Performance** — `duration_ms`, `memory_mb`, `query_count`

**Error** — `error`, `error_type`, `stack_trace`

**Task** — `task_id`, `task_name`, `queue`, `attempt`

### Schema Enforcement

The library's `enforce_schema` processor runs before rendering. It checks every field against the known schema:

- Known fields (required + auto + any optional group) → stay at top level
- Unknown fields → moved into a `context` sub-dict

This prevents field sprawl in Loki while keeping the data queryable. Example:

```python
log.info("VTT event", method="POST", vtt_system="foundry", world_id="abc")
```

Produces:

```json
{
  "event": "VTT event",
  "service": "seneschal",
  "environment": "prod",
  "level": "info",
  "timestamp": "2026-01-25T15:42:00.123456Z",
  "logger": "seneschal.vtt",
  "method": "POST",
  "context": {
    "vtt_system": "foundry",
    "world_id": "abc"
  }
}
```

`method` is in the HTTP group, so it stays top-level. `vtt_system` and `world_id` are unknown, so they go into `context`.

### Adding New Fields to the Schema

If you find yourself consistently using a field across projects and querying on it in Loki:

1. Add the field to the appropriate group in `fbnapps_logging/_schema.py` (or create a new group)
2. Bump the library version
3. Update consuming projects

This is intentional friction — the schema grows deliberately, not accidentally.

### Pydantic Log Schema Model — MANDATORY

Every application MUST define a Pydantic model declaring its complete context field schema. This is not optional. The model lives at `<app>/log_schema.py` (or `<app>/models/log_schema.py`) and declares every field that will appear under the app's namespace key in `context`. Context fields that are not declared in the model do not get logged. See `standards/structured-logging-schema.md` for the full specification, model structure, and usage patterns.

Code review and audit commands treat a missing Pydantic log schema model as a **HIGH** severity finding. If the app uses structured logging, it has a model. No exceptions.

### Namespaced Context Fields

For app-specific structured data, use the app name as a namespace key when logging. The schema enforcement processor will place the entire object under `context`:

```python
log.info("Sync complete", finsync={"catfood": "good", "dogfood": "bad"})
```

Produces:

```json
{
  "event": "Sync complete",
  "context": {
    "finsync": {
      "catfood": "good",
      "dogfood": "bad"
    }
  }
}
```

These nested fields become `context.finsync.catfood` and `context.finsync.dogfood` in the log body. When declared in the app's Alloy ingestion pipeline, they are extracted as structured metadata and become directly queryable in Grafana without `| json` parsing. See homelab architecture docs for pipeline configuration.

**Alloy pipeline requirement:** Every service that logs namespaced context fields MUST have a corresponding Alloy pipeline config in the monitoring stack (`/srv/homelab/monitoring/data/alloy/config.alloy`) declaring `stage.json` extractions for those fields. Without the pipeline config, namespaced fields are written to the log body but never extracted as structured metadata — they exist but are not queryable without `| json` parsing, defeating the purpose of the namespaced pattern. A missing Alloy pipeline config for a service using namespaced context fields is a **MEDIUM** severity finding in observability audits.

---

## Log Levels

| Level | When to Use | Examples |
|-------|-------------|----------|
| `debug` | Detailed diagnostic info for development | Configuration values, detailed request flow, parsing steps |
| `info` | General informational messages | Service startup, request completed, job started |
| `warning` | Warning conditions that don't prevent operation | Deprecated feature used, retry attempt, fallback triggered |
| `error` | Error conditions that prevent operation | Failed authentication, database connection error, handler crash |
| `critical` | Critical failures requiring immediate attention | Service unable to start, all retries exhausted, data corruption |

---

## Anti-Patterns

Code review will flag these as issues:

- **Using `print()` instead of structured logger** — all output must go through the library (CLI output like help text and user-facing messages are exempt)
- **Configuring structlog directly** — use `configure_logging()` or `configure_observability()` from the library, never `structlog.configure()` in project code
- **f-string log messages** — use structured fields instead: `log.info("User action", user_id=user_id)` not `log.info(f"User {user_id} performed action")`
- **Logging full request/response bodies** — PII risk and volume; log summary fields instead
- **Catching and logging exceptions without re-raising or handling** — swallowed errors hide bugs
- **Hardcoded log level** — read from environment config, not a constant in code
- **`logging.basicConfig()` alongside structlog** — conflicts with structlog's configuration
- **Nested JSON objects in top-level log fields** — breaks Loki indexing; flatten to dot-notation keys. Nesting inside `context` is fine — that's the intended pattern for app-specific structured data
- **Logging at `info` level inside tight loops** — use `debug` or sample
- **Manual trace ID generation** — use OpenTelemetry context, not UUID or random strings
- **Logging secrets, tokens, or API keys** — even in debug level, even "temporarily"
- **Inventing custom field names** — use fields from the schema's optional groups; if a field doesn't exist, either use `context` (automatic) or propose it as a schema addition
- **Relying on framework default error responses without logging** — FastAPI, Flask, Express, etc. return error responses for validation failures, auth rejections, and unhandled exceptions without logging anything. A custom exception handler or middleware must catch these and log them via the structured logger. Every 4xx/5xx that leaves the service must have a corresponding log entry

---

## Security

### PII and Sensitive Data

**Never log:**
- Passwords, API keys, tokens, secrets
- Credit card numbers, SSNs, financial data
- Full email addresses (use hashed or masked versions)
- Session tokens, authentication credentials

**Sanitize before logging:**
- User input (potential injection attacks)
- File paths (may contain usernames)
- URLs (may contain query params with sensitive data)

### Error Messages

When logging exceptions:
- Include error type and message
- Include stack trace for `error` and `critical` levels
- Sanitize error messages that might contain sensitive data

---

## OpenTelemetry Tracing (traced tier only)

### Overview

OpenTelemetry provides distributed tracing to track requests across service boundaries. Traces are exported to Tempo and correlated with logs via trace ID. The library handles all OTel configuration — projects only need to create spans for significant operations.

### Required Environment Variables

```bash
# Required (all projects)
ENVIRONMENT=prod

# Required (traced tier only)
OTEL_SERVICE_NAME=my-service
OTEL_EXPORTER_OTLP_ENDPOINT=https://tempo.local.fbnapps.com

# Optional (traced tier)
OTEL_TRACES_SAMPLER=always_on
OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf
```

### Span Naming Conventions

| Operation Type | Span Name Pattern | Example |
|---------------|-------------------|---------|
| HTTP endpoint | `HTTP {method} {route}` | `HTTP POST /command` |
| WebSocket | `WS {event}` | `WS connection`, `WS message` |
| Database | `DB {operation} {table}` | `DB SELECT users` |
| External call | `{service} {operation}` | `HomeAssistant light.turn_on` |
| Internal | `{module}.{function}` | `classification.classify_intent` |

### Span Attributes

**Required attributes for HTTP spans:**

| Attribute | Description | Example |
|-----------|-------------|---------|
| `http.method` | HTTP method | `POST` |
| `http.route` | Route pattern | `/command` |
| `http.status_code` | Response status | `200` |
| `http.url` | Full URL | `http://pao:8000/command` |

**Required attributes for all spans:**

| Attribute | Description | Example |
|-----------|-------------|---------|
| `service.name` | Service name | `pao` |
| `service.version` | Service version | `1.0.0` |
| `deployment.environment` | Environment | `dev`, `prod` |

### Context Propagation

Use W3C Trace Context for propagating trace context between services:

```
traceparent: 00-{trace_id}-{span_id}-{flags}
```

Auto-instrumentation (handled by the library) automatically extracts incoming headers and injects them on outgoing httpx/requests calls.

### Creating Custom Spans

```python
tracer = get_tracer(__name__)

with tracer.start_as_current_span("classify_intent") as span:
    span.set_attribute("input.length", len(text))
    result = classify(text)
    span.set_attribute("intent", result.intent)
    return result
```

### Log-Trace Correlation

The library's trace context processor automatically injects `trace_id` and `span_id` into all log entries when an OTel context exists. No manual correlation needed.

**Grafana correlation:** Configure Loki data source with "Derived fields" to link `trace_id` → Tempo for seamless log-to-trace navigation.

---

## Performance Considerations

### Log Volume
- Avoid logging in tight loops
- Use appropriate log levels (don't log everything as `info`)
- Sample high-frequency events if needed

### Storage Overhead
- JSON logs use ~1.5-2x more space than plain text
- Keep top-level fields simple (avoid nested objects outside of `context`)
- Maximum recommended log size: 64KB per entry (Loki default limit)

### Indexing Strategy — Three-Tier Field Model

Loki has three tiers for field storage. Understanding these tiers is important for choosing how to query and structure your logs:

- **Labels** (indexed, fast): `service`, `environment`, `level`, `logger` — low cardinality only (< 100 unique values per label). These are the primary stream selectors in LogQL queries.
- **Structured metadata** (queryable, not indexed): Schema fields + declared context fields. Filterable within a stream without parsing the log body. Declared in the app's Alloy pipeline.
- **Context blob** (in log body): Undeclared fields that live inside the `context` JSON object. Scannable with `| json` but not extracted — use only as a fallback for ad-hoc debugging, not for dashboards or alerts.

---

## Testing

The library ships with its own tests. Projects should additionally verify:

1. All log output goes through `get_logger()` (no `print()` or `logging.getLogger()`)
2. Structured fields are used (no f-strings in log messages)
3. `configure_logging()` or `configure_observability()` is called at startup
4. Traced tier: custom spans created for significant operations

### Example Project Test

```python
import io
import json
import structlog
from fbnapps_logging import configure_logging, get_logger

def test_logging_configured():
    """Verify our app produces compliant log output."""
    output = io.StringIO()
    configure_logging(service_name="my-service", environment="prod", json=True)
    structlog.configure(
        logger_factory=structlog.PrintLoggerFactory(file=output),
        cache_logger_on_first_use=False,
    )

    log = get_logger("my_module")
    log.info("test event", user_id="abc")

    output.seek(0)
    entry = json.loads(output.readline())

    assert entry["service"] == "my-service"
    assert entry["environment"] == "prod"
    assert entry["level"] == "info"
    assert entry["event"] == "test event"
    assert entry["logger"] == "my_module"
    assert entry["user_id"] == "abc"
    assert "timestamp" in entry
```

---

## Migration Guide

### From Custom structlog Configuration

1. **Install the library**
   ```bash
   pip install git+file:///srv/dev/tools/fbnapps-logging
   ```

2. **Replace configuration code**
   - Delete your `config/observability.py` or equivalent
   - Delete any custom structlog processor definitions
   - Replace with a single `configure_logging()` or `configure_observability()` call at startup

3. **Replace logger creation**
   - `structlog.get_logger()` → `from fbnapps_logging import get_logger; get_logger(__name__)`
   - `logging.getLogger()` → same as above
   - Delete `logging.basicConfig()` calls

4. **Update log statements**
   - Replace `print()` with logger calls
   - Replace f-strings with structured fields
   - Rename fields to match the schema (the `enforce_schema` processor will catch mismatches by pushing unknown fields to `context` — check your Loki queries after migration)

5. **If traced tier: switch to `configure_observability()`**
   - Install with `[traced]` extras
   - Replace `configure_logging()` with `configure_observability()`
   - Set OTEL environment variables in deployment config
   - Add `observability.tier: traced` to `project.yaml`

6. **Update requirements**
   - Add `fbnapps-logging` (or `fbnapps-logging[traced]`) to `requirements.txt` or `pyproject.toml`
   - Remove direct `structlog` dependency (it's a transitive dep of the library)
   - Remove direct `opentelemetry-*` dependencies if traced tier (transitive)

### Backward Compatibility

- Projects using UUID-based trace_id should migrate to 32-char hex format
- Old logs without span_id will still work but won't have full trace correlation
- Context fields are queryable as structured metadata when declared in the app's ingestion pipeline. See homelab architecture docs for pipeline configuration.

---

## Other Languages

### JavaScript/Node.js (Recommended: pino)

**Note:** `fbnapps-logging` is Python-only. A Node.js equivalent (`fbnapps-logging-js`) should follow the same field schema and use pino as the backend. Not yet implemented.

### Go (Recommended: zap)

**Note:** Not yet implemented. Same field schema applies.

---

## References

### OpenTelemetry
- [OpenTelemetry Python Documentation](https://opentelemetry.io/docs/languages/python/)
- [OpenTelemetry Logs Specification](https://opentelemetry.io/docs/specs/otel/logs/)
- [OpenTelemetry Tracing Specification](https://opentelemetry.io/docs/specs/otel/trace/)
- [W3C Trace Context](https://www.w3.org/TR/trace-context/)

### Grafana Stack
- [Grafana Tempo Documentation](https://grafana.com/docs/tempo/latest/)
- [Grafana Loki Best Practices](https://grafana.com/blog/all-things-logs-best-practices-for-logging-and-grafana-loki/)
- [Correlate Logs and Traces in Grafana](https://grafana.com/docs/grafana/latest/datasources/tempo/configure-tempo-data-source/#trace-to-logs)

### Structured Logging
- [Structured Logging Best Practices (Uptrace)](https://uptrace.dev/glossary/structured-logging)
- [JSON Logging Guide (Dash0)](https://www.dash0.com/guides/json-logging)
- [structlog Documentation](https://www.structlog.org/)

### Library
- [fbnapps-logging source](/srv/dev/tools/fbnapps-logging)
- [Field schema source](/srv/dev/tools/fbnapps-logging/src/fbnapps_logging/_schema.py)
