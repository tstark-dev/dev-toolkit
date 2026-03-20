"""
Structured logging configuration for Python projects.

Implements the dev-toolkit logging standard using structlog.
See: /srv/dev/tools/dev-toolkit/standards/logging.md
"""

import logging
import os
import sys
from typing import Any

import structlog
from structlog.types import EventDict, Processor


def add_service_context(
    logger: logging.Logger, method_name: str, event_dict: EventDict
) -> EventDict:
    """Add service name and environment to all log entries."""
    # Read from environment or use defaults
    event_dict["service"] = os.getenv("SERVICE_NAME", "unknown")
    event_dict["environment"] = os.getenv("ENVIRONMENT", "dev")
    return event_dict


def configure_logging(
    service_name: str | None = None,
    environment: str | None = None,
    log_level: str = "INFO",
    log_file: str | None = None,
) -> None:
    """
    Configure structured logging for the application.

    Args:
        service_name: Service name (overrides SERVICE_NAME env var)
        environment: Environment name (overrides ENVIRONMENT env var)
        log_level: Global log level (DEBUG, INFO, WARNING, ERROR, CRITICAL)
        log_file: Optional file path for logging (None = stdout only)
    """
    # Set environment variables for processor to read
    if service_name:
        os.environ["SERVICE_NAME"] = service_name
    if environment:
        os.environ["ENVIRONMENT"] = environment

    # Parse log level
    level = getattr(logging, log_level.upper(), logging.INFO)

    # Configure stdlib logging
    logging.basicConfig(
        format="%(message)s",
        stream=sys.stdout,
        level=level,
    )

    # Add file handler if specified
    if log_file:
        file_handler = logging.FileHandler(log_file)
        file_handler.setLevel(level)
        logging.root.addHandler(file_handler)

    # Determine if we should use pretty console output (dev mode)
    is_dev = os.getenv("ENVIRONMENT", "dev") == "dev" and log_level.upper() == "DEBUG"

    # Configure structlog processors
    processors: list[Processor] = [
        # Add log level
        structlog.stdlib.add_log_level,
        # Add logger name (module path)
        structlog.stdlib.add_logger_name,
        # Add timestamp in ISO 8601 format (UTC)
        structlog.processors.TimeStamper(fmt="iso", utc=True),
        # Merge context variables (trace_id, etc.)
        structlog.contextvars.merge_contextvars,
        # Add service and environment
        add_service_context,
        # Add call site info (filename, lineno, func_name)
        structlog.processors.CallsiteParameterAdder(
            parameters=[
                structlog.processors.CallsiteParameter.FILENAME,
                structlog.processors.CallsiteParameter.LINENO,
                structlog.processors.CallsiteParameter.FUNC_NAME,
            ]
        ),
        # Format stack traces
        structlog.processors.StackInfoRenderer(),
        # Format exceptions
        structlog.processors.format_exc_info,
        # Decode unicode
        structlog.processors.UnicodeDecoder(),
    ]

    # Choose renderer based on environment
    if is_dev:
        # Pretty console output for development
        processors.append(structlog.dev.ConsoleRenderer())
    else:
        # JSON output for production
        processors.append(structlog.processors.JSONRenderer())

    # Configure structlog
    structlog.configure(
        processors=processors,
        wrapper_class=structlog.stdlib.BoundLogger,
        context_class=dict,
        logger_factory=structlog.stdlib.LoggerFactory(),
        cache_logger_on_first_use=True,
    )


def get_logger(name: str | None = None) -> structlog.stdlib.BoundLogger:
    """
    Get a logger instance.

    Args:
        name: Logger name (typically __name__). If None, uses root logger.

    Returns:
        Configured structlog logger
    """
    return structlog.get_logger(name)


def bind_context(**kwargs: Any) -> None:
    """
    Bind context variables to all subsequent log entries in this context.

    Commonly used for request-scoped values like trace_id, user_id, etc.

    Example:
        bind_context(trace_id="550e8400-e29b-41d4-a716-446655440000")
        logger.info("Request started")  # Includes trace_id
        logger.info("Request completed")  # Includes trace_id

    Args:
        **kwargs: Key-value pairs to bind to logging context
    """
    structlog.contextvars.bind_contextvars(**kwargs)


def unbind_context(*keys: str) -> None:
    """
    Remove specific context variables.

    Args:
        *keys: Context variable names to remove
    """
    structlog.contextvars.unbind_contextvars(*keys)


def clear_context() -> None:
    """Clear all context variables."""
    structlog.contextvars.clear_contextvars()
