"""
Root conftest.py — marker registration and shared fixtures.

Implements the dev-toolkit testing standard.
See: /srv/dev/tools/dev-toolkit/standards/testing.md
"""

import pytest


def pytest_configure(config):
    """Register custom markers to avoid warnings and document available markers."""
    config.addinivalue_line("markers", "unit: Unit tests — no external service contact")
    config.addinivalue_line("markers", "integration: Integration tests — may contact services")
    config.addinivalue_line("markers", "db: Tests involving database operations")
    config.addinivalue_line("markers", "auth: Tests involving authentication")


# ---------------------------------------------------------------------------
# Shared fixtures
# ---------------------------------------------------------------------------
# Add project-wide fixtures below. Examples:
#
# @pytest.fixture
# def db_connection():
#     """Disposable database connection for integration tests.
#
#     Requires pytest-postgresql. Install with:
#         pip install pytest-postgresql
#
#     Usage:
#         @pytest.mark.integration
#         @pytest.mark.db
#         def test_something(db_connection):
#             db_connection.execute("SELECT 1")
#     """
#     # See pytest-postgresql docs for setup:
#     # https://pytest-postgresql.readthedocs.io/
#     pass
