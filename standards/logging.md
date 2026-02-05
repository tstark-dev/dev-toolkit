# Observability Standard

All dev-toolkit projects must implement structured logging and distributed tracing using OpenTelemetry.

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

All services run on machine_11 as Docker containers.

---

## OpenTelemetry Tracing

### Overview

OpenTelemetry provides distributed tracing to track requests across service boundaries. Traces are exported to Tempo and correlated with logs via trace ID.

### Trace Architecture

```
Request Entry → Span Created → Child Spans → Span Ended → Export to Tempo
                    │
                    └── trace_id injected into all logs
```

### Required Configuration

**Environment Variables:**

```bash
OTEL_SERVICE_NAME=pao                           # Service name (from project.yaml)
OTEL_EXPORTER_OTLP_ENDPOINT=https://tempo.local.fbnapps.com
OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf       # or grpc
OTEL_TRACES_SAMPLER=always_on                   # or parentbased_traceidratio for sampling
OTEL_TRACES_SAMPLER_ARG=1.0                     # Sample rate (1.0 = 100%)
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

Example header:
```
traceparent: 00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01
```

**Python (automatic with OpenTelemetry instrumentation):**
```python
# Incoming: automatically extracted from headers
# Outgoing: automatically injected into headers for httpx/requests/aiohttp
```

### Python Implementation

**Dependencies:**
```
opentelemetry-api
opentelemetry-sdk
opentelemetry-exporter-otlp-proto-http
opentelemetry-instrumentation-fastapi
opentelemetry-instrumentation-httpx
opentelemetry-instrumentation-logging
```

**Configuration (in app startup):**
```python
from opentelemetry import trace
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.resources import Resource, SERVICE_NAME, SERVICE_VERSION, DEPLOYMENT_ENVIRONMENT
from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor
from opentelemetry.instrumentation.httpx import HTTPXClientInstrumentor

def configure_tracing(service_name: str, environment: str, version: str = "1.0.0"):
    resource = Resource(attributes={
        SERVICE_NAME: service_name,
        SERVICE_VERSION: version,
        DEPLOYMENT_ENVIRONMENT: environment,
    })

    provider = TracerProvider(resource=resource)
    processor = BatchSpanProcessor(OTLPSpanExporter())
    provider.add_span_processor(processor)
    trace.set_tracer_provider(provider)

    # Auto-instrument FastAPI
    FastAPIInstrumentor.instrument()

    # Auto-instrument outgoing HTTP calls
    HTTPXClientInstrumentor().instrument()

def get_tracer(name: str) -> trace.Tracer:
    return trace.get_tracer(name)
```

**Creating custom spans:**
```python
tracer = get_tracer(__name__)

with tracer.start_as_current_span("classify_intent") as span:
    span.set_attribute("input.length", len(text))
    result = classify(text)
    span.set_attribute("intent", result.intent)
    return result
```

### Log-Trace Correlation

Logs MUST include `trace_id` and `span_id` from the current OpenTelemetry context:

```python
from opentelemetry import trace

def get_trace_context() -> dict:
    span = trace.get_current_span()
    ctx = span.get_span_context()
    if ctx.is_valid:
        return {
            "trace_id": format(ctx.trace_id, "032x"),
            "span_id": format(ctx.span_id, "016x"),
        }
    return {}
```

**structlog processor for automatic injection:**
```python
def add_trace_context(logger, method_name, event_dict):
    ctx = get_trace_context()
    event_dict.update(ctx)
    return event_dict
```

---

## Log Format

**Production:** JSON Lines (one JSON object per line)
**Development:** Pretty console output (optional, for developer experience)

### Example Production Log

```json
{
  "timestamp": "2026-01-25T15:42:00.123456Z",
  "level": "info",
  "message": "Request completed",
  "service": "pao",
  "environment": "prod",
  "trace_id": "0af7651916cd43dd8448eb211c80319c",
  "span_id": "b7ad6b7169203331",
  "logger": "pao.api.app",
  "filename": "app.py",
  "lineno": 62,
  "func_name": "log_requests",
  "method": "GET",
  "path": "/health",
  "status_code": 200,
  "duration_ms": 1.25
}
```

---

## Required Fields

All log entries MUST include these fields:

| Field | Type | Description | Example |
|-------|------|-------------|---------|
| `timestamp` | string | ISO 8601 timestamp in UTC | `"2026-01-25T15:42:00.123456Z"` |
| `level` | string | Log level (lowercase) | `"debug"`, `"info"`, `"warning"`, `"error"`, `"critical"` |
| `message` | string | Human-readable log message | `"Request completed"` |
| `service` | string | Service name (from project.yaml) | `"pao"`, `"financial_sync"` |
| `environment` | string | Deployment environment | `"dev"`, `"prod"` |

---

## Recommended Fields

These fields SHOULD be included when applicable:

| Field | Type | Description | Example |
|-------|------|-------------|---------|
| `trace_id` | string | OpenTelemetry trace ID (32 hex chars) | `"0af7651916cd43dd8448eb211c80319c"` |
| `span_id` | string | OpenTelemetry span ID (16 hex chars) | `"b7ad6b7169203331"` |
| `logger` | string | Logger/module name | `"pao.api.app"` |
| `filename` | string | Source file name | `"app.py"` |
| `lineno` | integer | Line number in source file | `62` |
| `func_name` | string | Function name | `"log_requests"` |

### Call Site Information

Include `filename`, `lineno`, and `func_name` for all log levels except `debug` (optional for debug to reduce overhead).

### Trace Correlation

For request-scoped operations:
- Extract `trace_id` and `span_id` from OpenTelemetry context
- Inject into all log entries automatically via structlog processor
- Use 32-character hex format for trace_id (OpenTelemetry standard)
- Use 16-character hex format for span_id (OpenTelemetry standard)

**Grafana correlation:** In Grafana, configure Loki data source with "Derived fields" to link `trace_id` to Tempo for seamless log-to-trace navigation.

---

## Optional Fields

Domain-specific fields may be added as needed:

### HTTP/API Context
- `method` - HTTP method (`"GET"`, `"POST"`)
- `path` - Request path (`"/api/health"`)
- `status_code` - HTTP status code (`200`, `404`)
- `duration_ms` - Request duration in milliseconds

### User Context
- `user_id` - User identifier
- `account_id` - Account identifier
- `session_id` - Session identifier

### Performance Metrics
- `duration_ms` - Operation duration
- `memory_mb` - Memory usage
- `query_count` - Number of database queries

### Error Context
- `error` - Error message string
- `error_type` - Exception class name
- `stack_trace` - Full stack trace (for errors only)

---

## Log Levels

Use standard log levels consistently:

| Level | When to Use | Examples |
|-------|-------------|----------|
| `debug` | Detailed diagnostic info for development | Configuration values, detailed request flow, parsing steps |
| `info` | General informational messages | Service startup, request completed, job started |
| `warning` | Warning conditions that don't prevent operation | Deprecated feature used, retry attempt, fallback triggered |
| `error` | Error conditions that prevent operation | Failed authentication, database connection error, handler crash |
| `critical` | Critical failures requiring immediate attention | Service unable to start, all retries exhausted, data corruption |

---

## Implementation Requirements

### Logger Configuration

1. **Service Name**
   - Read from `project.yaml` `service_name` field
   - Set once during logger initialization
   - Static value for all log entries from this service

2. **Environment**
   - Read from environment variable `ENVIRONMENT` or `ENV`
   - Default to `"dev"` if not set
   - Valid values: `"dev"`, `"prod"`

3. **Timestamp Format**
   - Always ISO 8601 with microseconds
   - Always UTC timezone
   - Format: `YYYY-MM-DDTHH:MM:SS.ffffffZ`

4. **Output Destination**
   - Production: stdout (captured by Docker/Loki)
   - Optional: file logging for local debugging
   - Never log to both stdout and file in production (duplicate logs)

### Context Binding

Support dynamic context binding for request-scoped values:

```python
# Example: Python with structlog
logger.bind(trace_id=request_id, user_id=user.id)
logger.info("User action performed", action="login")
# Output includes trace_id and user_id in all subsequent logs
```

### Data Types

Use appropriate JSON data types:
- **Strings:** Message, service, logger, filenames, IDs
- **Numbers:** Line numbers, status codes, durations, counts
- **Booleans:** Flags, success indicators
- **Never:** Mixed types for same field across log entries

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

## Performance Considerations

### Log Volume
- Avoid logging in tight loops
- Use appropriate log levels (don't log everything as `info`)
- Sample high-frequency events if needed

### Storage Overhead
- JSON logs use ~1.5-2x more space than plain text
- Keep custom fields simple (avoid nested objects)
- Maximum recommended log size: 64KB per entry (Loki default limit)

### Indexing Strategy
- Loki indexes labels (service, environment, level)
- Keep label cardinality low (< 100 unique values per label)
- Use structured metadata for high-cardinality fields (pod names, trace IDs)

---

## Language-Specific Implementations

### Python (Recommended: structlog + OpenTelemetry)

**Why structlog + OpenTelemetry:**
- Native JSON support with structlog
- Distributed tracing with OpenTelemetry
- Automatic trace context injection
- Auto-instrumentation for FastAPI, httpx, etc.

**Dependencies:**
```
# Logging
structlog

# OpenTelemetry core
opentelemetry-api
opentelemetry-sdk

# Exporters
opentelemetry-exporter-otlp-proto-http

# Auto-instrumentation
opentelemetry-instrumentation-fastapi
opentelemetry-instrumentation-httpx
opentelemetry-instrumentation-logging
```

**Complete initialization:**
```python
import structlog
from opentelemetry import trace
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.resources import Resource, SERVICE_NAME, SERVICE_VERSION, DEPLOYMENT_ENVIRONMENT
from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor
from opentelemetry.instrumentation.httpx import HTTPXClientInstrumentor

def get_trace_context(logger, method_name, event_dict):
    """Structlog processor to inject trace context."""
    span = trace.get_current_span()
    ctx = span.get_span_context()
    if ctx.is_valid:
        event_dict["trace_id"] = format(ctx.trace_id, "032x")
        event_dict["span_id"] = format(ctx.span_id, "016x")
    return event_dict

def configure_observability(
    service_name: str,
    environment: str,
    version: str = "1.0.0",
    tempo_endpoint: str = "https://tempo.local.fbnapps.com",
):
    # Configure tracing
    resource = Resource(attributes={
        SERVICE_NAME: service_name,
        SERVICE_VERSION: version,
        DEPLOYMENT_ENVIRONMENT: environment,
    })
    provider = TracerProvider(resource=resource)
    exporter = OTLPSpanExporter(endpoint=f"{tempo_endpoint}/v1/traces")
    provider.add_span_processor(BatchSpanProcessor(exporter))
    trace.set_tracer_provider(provider)

    # Auto-instrument
    FastAPIInstrumentor.instrument()
    HTTPXClientInstrumentor().instrument()

    # Configure structlog with trace context injection
    structlog.configure(
        processors=[
            structlog.contextvars.merge_contextvars,
            structlog.processors.add_log_level,
            structlog.processors.TimeStamper(fmt="iso", utc=True),
            get_trace_context,  # Inject trace_id and span_id
            structlog.processors.JSONRenderer(),
        ],
        wrapper_class=structlog.make_filtering_bound_logger(logging.INFO),
        context_class=dict,
        logger_factory=structlog.PrintLoggerFactory(),
        cache_logger_on_first_use=True,
    )

def get_logger(name: str):
    return structlog.get_logger(name)

def get_tracer(name: str):
    return trace.get_tracer(name)
```

**Usage:**
```python
# Initialize once at startup
configure_observability(
    service_name="pao",
    environment="prod",
)

# Get logger and tracer
logger = get_logger(__name__)
tracer = get_tracer(__name__)

# Logs automatically include trace_id and span_id
logger.info("Request received", path="/command")

# Create custom spans for important operations
with tracer.start_as_current_span("process_audio") as span:
    span.set_attribute("audio.size_bytes", len(audio_data))
    result = transcribe(audio_data)
    span.set_attribute("transcript.length", len(result))
    logger.info("Audio transcribed", words=len(result.split()))
```

### JavaScript/Node.js (Recommended: pino)

**Why pino:**
- Fast JSON logging
- Low overhead
- Child loggers for context binding

**Note:** Template not yet available. Python projects only at this time.

### Go (Recommended: zap)

**Why zap:**
- Zero-allocation logger
- Structured logging native
- Excellent performance

**Note:** Template not yet available. Python projects only at this time.

---

## Testing

### Required Tests

**Logging:**
1. Verify all required fields present
2. Verify timestamp is ISO 8601 UTC
3. Verify JSON is valid and parseable
4. Verify log levels work correctly
5. Verify context binding propagates fields
6. Verify trace_id and span_id present when in trace context

**Tracing:**
1. Verify spans created for HTTP endpoints
2. Verify span attributes set correctly
3. Verify trace context propagated to downstream calls
4. Verify spans exported to Tempo (integration test)

### Example Tests (Python)
```python
def test_structured_logging():
    log_output = capture_logs()
    logger.info("test message", custom_field="value")

    log_entry = json.loads(log_output)
    assert log_entry["message"] == "test message"
    assert log_entry["service"] == "my_service"
    assert log_entry["environment"] in ["dev", "prod"]
    assert "timestamp" in log_entry
    assert log_entry["level"] == "info"

def test_trace_context_in_logs():
    """Verify logs include trace context when inside a span."""
    tracer = get_tracer(__name__)
    log_output = capture_logs()

    with tracer.start_as_current_span("test_span"):
        logger.info("message inside span")

    log_entry = json.loads(log_output)
    assert "trace_id" in log_entry
    assert "span_id" in log_entry
    assert len(log_entry["trace_id"]) == 32  # 128-bit hex
    assert len(log_entry["span_id"]) == 16   # 64-bit hex

def test_span_attributes():
    """Verify custom span attributes are set."""
    tracer = get_tracer(__name__)
    spans = capture_spans()

    with tracer.start_as_current_span("process") as span:
        span.set_attribute("custom.attr", "value")

    assert spans[0].attributes["custom.attr"] == "value"
```

---

## Migration Guide

### Migrating Existing Projects

1. **Install dependencies**
   ```bash
   pip install structlog opentelemetry-api opentelemetry-sdk \
     opentelemetry-exporter-otlp-proto-http \
     opentelemetry-instrumentation-fastapi \
     opentelemetry-instrumentation-httpx
   ```

2. **Add observability configuration**
   - Create `config/observability.py` with `configure_observability()` function
   - Call at application startup before creating FastAPI app
   - Set environment variables for OTEL configuration

3. **Update log statements**
   - Replace old logger with structlog
   - Remove manual trace_id generation (now automatic from OpenTelemetry)
   - Rename fields to match standard:
     - `log_level` → `level`
     - `event` → `message`
     - `request_id` → `trace_id` (now 32-char hex, not UUID)

4. **Add custom spans for important operations**
   - Wrap significant processing blocks with spans
   - Add meaningful attributes to spans
   - Use consistent naming conventions

5. **Update tests**
   - Add tests for trace context in logs
   - Add tests for span creation and attributes

6. **Configure Grafana**
   - Add Tempo as data source
   - Configure Loki derived field to link trace_id → Tempo
   - Create dashboards with log-trace correlation

### Environment Variables

Add to deployment configuration:

```bash
# Required
OTEL_SERVICE_NAME=my-service
OTEL_EXPORTER_OTLP_ENDPOINT=https://tempo.local.fbnapps.com
ENVIRONMENT=prod

# Optional
OTEL_TRACES_SAMPLER=always_on
OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf
```

### Backward Compatibility

- Projects using UUID-based trace_id should migrate to 32-char hex format
- Old logs without span_id will still work but won't have full trace correlation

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

---

## Compliance

Projects created with `dev init` after 2026-02-05 MUST implement the full observability standard (logging + tracing).

Projects created between 2026-01-25 and 2026-02-05 MUST implement structured logging; tracing is recommended.

Existing projects SHOULD migrate when convenient.
