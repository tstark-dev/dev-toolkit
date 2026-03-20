"""
Example usage of structured logging.

See: /srv/dev/tools/dev-toolkit/standards/logging.md
"""

import uuid

from .config import bind_context, clear_context, configure_logging, get_logger

# Initialize logging (typically done in main.py or __init__.py)
configure_logging(
    service_name="my-service",
    environment="prod",  # or "dev"
    log_level="INFO",
)

# Get logger instance (typically at module level)
logger = get_logger(__name__)


def basic_logging():
    """Basic logging examples."""

    # Simple log messages
    logger.debug("Detailed diagnostic information")
    logger.info("General informational message")
    logger.warning("Warning condition occurred")
    logger.error("Error condition occurred")
    logger.critical("Critical failure")


def structured_fields():
    """Logging with additional structured fields."""

    # Add custom fields with extra keyword arguments
    logger.info(
        "User login successful",
        user_id=12345,
        username="john_doe",
        ip_address="192.168.1.100",
    )

    # HTTP request logging
    logger.info(
        "API request completed",
        method="GET",
        path="/api/users/123",
        status_code=200,
        duration_ms=45.2,
    )

    # Database operation
    logger.debug(
        "Database query executed",
        query="SELECT * FROM users WHERE id = ?",
        rows_returned=1,
        duration_ms=12.5,
    )


def request_tracing():
    """Using context binding for request tracing."""

    # Generate trace ID at request entry point
    trace_id = str(uuid.uuid4())

    # Bind trace_id to all logs in this request
    bind_context(trace_id=trace_id)

    # All subsequent logs automatically include trace_id
    logger.info("Request started")
    logger.info("Processing request")
    logger.info("Request completed")

    # Clear context after request completes
    clear_context()


def http_request_example():
    """Full HTTP request lifecycle example."""

    # Generate trace ID
    trace_id = str(uuid.uuid4())

    # Bind request context
    bind_context(
        trace_id=trace_id,
        method="POST",
        path="/api/orders",
    )

    logger.info("Request received")

    try:
        # Simulate processing
        logger.debug("Validating request body")
        logger.debug("Creating order in database")

        # Log with additional context
        logger.info(
            "Order created successfully",
            order_id=789,
            total_amount=99.99,
        )

        # Log response
        logger.info(
            "Request completed",
            status_code=201,
            duration_ms=156.3,
        )

    except Exception as e:
        # Log exception with full stack trace
        logger.error(
            "Request failed",
            error=str(e),
            status_code=500,
            exc_info=True,  # Includes full stack trace
        )
        raise

    finally:
        # Always clear context after request
        clear_context()


def error_handling():
    """Error logging examples."""

    try:
        # Simulate error
        result = 1 / 0

    except ZeroDivisionError as e:
        # Log error with exception info
        logger.error(
            "Division by zero error",
            error=str(e),
            exc_info=True,  # Include stack trace
        )

    try:
        # Simulate another error
        raise ValueError("Invalid input")

    except ValueError as e:
        # Log error with context
        logger.error(
            "Validation failed",
            error=str(e),
            input_value="invalid",
            expected_type="integer",
        )


def background_job_example():
    """Background job/task logging."""

    job_id = "job-123"
    execution_id = str(uuid.uuid4())

    # Bind job context
    bind_context(
        job_id=job_id,
        execution_id=execution_id,
    )

    logger.info("Job started")

    try:
        logger.debug("Loading job configuration")
        logger.debug("Connecting to database")

        # Simulate processing
        items_processed = 150

        logger.info(
            "Job completed successfully",
            items_processed=items_processed,
            duration_ms=5432.1,
        )

    except Exception as e:
        logger.error(
            "Job failed",
            error=str(e),
            exc_info=True,
        )
        raise

    finally:
        clear_context()


def email_processing_example():
    """Domain-specific example: Email processing."""

    trace_id = str(uuid.uuid4())

    bind_context(
        trace_id=trace_id,
        account_name="john@example.com",
    )

    logger.info("Processing account emails")

    # Log email count
    logger.info("Found unread emails", count=5)

    # Process each email
    for email_id in ["msg-001", "msg-002", "msg-003"]:
        logger.debug(
            "Classifying email",
            email_id=email_id,
            subject="Meeting reminder",
        )

        logger.info(
            "Email classified",
            email_id=email_id,
            category="calendar",
            confidence=0.95,
        )

    logger.info("Account processing completed")
    clear_context()


# Example JSON output (production mode):
# {
#   "timestamp": "2026-01-25T15:42:00.123456Z",
#   "level": "info",
#   "message": "Request completed",
#   "service": "my-service",
#   "environment": "prod",
#   "logger": "example",
#   "filename": "example.py",
#   "lineno": 123,
#   "func_name": "http_request_example",
#   "trace_id": "550e8400-e29b-41d4-a716-446655440000",
#   "method": "POST",
#   "path": "/api/orders",
#   "status_code": 201,
#   "duration_ms": 156.3
# }
