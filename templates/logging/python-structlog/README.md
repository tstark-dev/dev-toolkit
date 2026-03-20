# Python Structured Logging Template

Reference implementation of the dev-toolkit logging standard using structlog.

**See:** `/srv/dev/tools/dev-toolkit/standards/logging.md` for the complete specification.

## Files

- `config.py` - Logger configuration and setup
- `example.py` - Usage examples and patterns
- `requirements.txt` - Dependencies

## Quick Start

### 1. Install Dependencies

```bash
pip install -r requirements.txt
```

### 2. Copy Template Files

Copy `config.py` to your project:

```bash
cp config.py src/myproject/config/logging.py
```

### 3. Initialize Logging

In your `main.py` or application entry point:

```python
from myproject.config.logging import configure_logging

configure_logging(
    service_name="my-service",  # From project.yaml
    environment="prod",         # From env var or config
    log_level="INFO",
)
```

### 4. Use Logger

In your modules:

```python
from myproject.config.logging import get_logger, bind_context

logger = get_logger(__name__)

# Simple logging
logger.info("Application started")

# Request tracing
bind_context(trace_id=request_id)
logger.info("Request completed", status_code=200)
```

## Configuration

### Environment Variables

- `SERVICE_NAME` - Service identifier (default: "unknown")
- `ENVIRONMENT` - Environment name (default: "dev")

### Log Levels

- `DEBUG` - Detailed diagnostic information
- `INFO` - General informational messages
- `WARNING` - Warning conditions
- `ERROR` - Error conditions
- `CRITICAL` - Critical failures

### Output Formats

- **Development:** Pretty console output (when `ENVIRONMENT=dev` and `log_level=DEBUG`)
- **Production:** JSON Lines (all other cases)

## Examples

See `example.py` for complete usage examples including:
- Basic logging
- Structured fields
- Request tracing
- Error handling
- Background jobs
- Domain-specific logging

## Testing

```python
import json
from myproject.config.logging import configure_logging, get_logger

def test_structured_logging(capsys):
    configure_logging(service_name="test", environment="prod", log_level="INFO")
    logger = get_logger("test")

    logger.info("test message", custom_field="value")

    captured = capsys.readouterr()
    log_entry = json.loads(captured.out)

    assert log_entry["message"] == "test message"
    assert log_entry["service"] == "test"
    assert log_entry["environment"] == "prod"
    assert log_entry["level"] == "info"
```
