# Structured Logging Standard

All dev-toolkit projects must use structured logging with JSON output for production environments.

## Purpose

- Enable log aggregation across services in Grafana Loki
- Provide consistent queryable fields for debugging and monitoring
- Support request tracing across distributed operations
- Maintain compatibility with industry standards (OpenTelemetry, W3C Trace Context)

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
  "trace_id": "550e8400-e29b-41d4-a716-446655440000",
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
| `trace_id` | string | Request/trace correlation ID (UUID) | `"550e8400-e29b-41d4-a716-446655440000"` |
| `logger` | string | Logger/module name | `"pao.api.app"` |
| `filename` | string | Source file name | `"app.py"` |
| `lineno` | integer | Line number in source file | `62` |
| `func_name` | string | Function name | `"log_requests"` |

### Call Site Information

Include `filename`, `lineno`, and `func_name` for all log levels except `debug` (optional for debug to reduce overhead).

### Trace Correlation

For request-scoped operations:
- Generate a `trace_id` (UUID v4) at request entry point
- Bind to logging context for entire request lifecycle
- Propagate to downstream services if applicable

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

### Python (Recommended: structlog)

**Why structlog:**
- Native JSON support
- Context binding for request tracing
- Processor pipeline for field manipulation
- Excellent performance

**Reference implementation:** See [`/templates/logging/python-structlog/`](../templates/logging/python-structlog/)

**Files:**
- `config.py` - Complete logger configuration matching this standard
- `example.py` - Usage patterns and examples
- `requirements.txt` - Dependencies
- `README.md` - Quick start guide

**Quick start:**
```python
from myproject.config.logging import configure_logging, get_logger, bind_context

# Initialize (in main.py)
configure_logging(
    service_name="my-service",
    environment="prod",
    log_level="INFO",
)

# Use in modules
logger = get_logger(__name__)
logger.info("Application started")

# Request tracing
bind_context(trace_id=request_id)
logger.info("Request completed", status_code=200)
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
1. Verify all required fields present
2. Verify timestamp is ISO 8601 UTC
3. Verify JSON is valid and parseable
4. Verify log levels work correctly
5. Verify context binding propagates fields

### Example Test (Python)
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
```

---

## Migration Guide

### Migrating Existing Projects

1. **Install logging library**
   - Python: `pip install structlog`
   - Node.js: `npm install pino`
   - Go: `go get -u go.uber.org/zap`

2. **Add configuration**
   - **Python:** Copy `config.py` from [`/templates/logging/python-structlog/`](../templates/logging/python-structlog/)
   - Update `service` name from `project.yaml`
   - Set `environment` from env var

3. **Update log statements**
   - Replace old logger with structured logger
   - Rename fields to match standard:
     - `log_level` → `level`
     - `event` → `message`
     - `request_id` → `trace_id`
   - Add required fields if missing

4. **Update tests**
   - Update assertions for new field names
   - Add tests for required fields

5. **Update Loki queries/dashboards**
   - Update field references in LogQL queries
   - Update Grafana dashboard panels

### Backward Compatibility

No backward compatibility required - this is a new standard. Projects may keep existing logging until ready to migrate.

---

## References

- [OpenTelemetry Logs Specification](https://opentelemetry.io/docs/specs/otel/logs/)
- [W3C Trace Context](https://www.w3.org/TR/trace-context/)
- [Grafana Loki Best Practices](https://grafana.com/blog/all-things-logs-best-practices-for-logging-and-grafana-loki/)
- [Structured Logging Best Practices (Uptrace)](https://uptrace.dev/glossary/structured-logging)
- [JSON Logging Guide (Dash0)](https://www.dash0.com/guides/json-logging)

---

## Compliance

Projects created with `dev init` after 2026-01-25 MUST implement this logging standard.

Existing projects SHOULD migrate when convenient.
