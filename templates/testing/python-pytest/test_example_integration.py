"""
Example integration tests demonstrating the dev-toolkit testing standard.

See: /srv/dev/tools/dev-toolkit/standards/testing.md

Key rules:
- Every test has @pytest.mark.integration
- Bring your own data — create test data in fixtures, clean up after
- Cleanup runs even on test failure (use yield fixtures or try/finally)
- Never assume pre-existing state in external services
"""

import pytest


# ---------------------------------------------------------------------------
# Example: database integration test with bring-your-own-data
# ---------------------------------------------------------------------------

@pytest.mark.integration
@pytest.mark.db
class TestUserRepository:
    """
    Integration tests for a user repository against a real database.

    Requires a database connection fixture (e.g., from pytest-postgresql).
    These tests demonstrate the bring-your-own-data pattern:
    - Each test creates the data it needs via fixtures
    - Fixtures clean up after themselves, even on failure
    - Tests never depend on pre-existing database state
    """

    @pytest.fixture
    def sample_user(self, db_connection):
        """Create a test user, yield it, then delete it."""
        cursor = db_connection.cursor()
        cursor.execute(
            "INSERT INTO users (name, email) VALUES (%s, %s) RETURNING id, name, email",
            ("Test User", "test@example.com"),
        )
        user = cursor.fetchone()
        db_connection.commit()
        yield {"id": user[0], "name": user[1], "email": user[2]}
        # Cleanup — runs even if the test fails
        cursor.execute("DELETE FROM users WHERE id = %s", (user[0],))
        db_connection.commit()

    def test_find_user_by_id(self, db_connection, sample_user):
        cursor = db_connection.cursor()
        cursor.execute("SELECT name, email FROM users WHERE id = %s", (sample_user["id"],))
        row = cursor.fetchone()

        assert row is not None
        assert row[0] == "Test User"
        assert row[1] == "test@example.com"

    def test_find_nonexistent_user(self, db_connection):
        cursor = db_connection.cursor()
        cursor.execute("SELECT * FROM users WHERE id = %s", (0,))
        row = cursor.fetchone()

        assert row is None


# ---------------------------------------------------------------------------
# Example: HTTP API integration test
# ---------------------------------------------------------------------------

@pytest.mark.integration
class TestHealthEndpoint:
    """
    Integration test against a running service.

    Requires the service to be running (e.g., via docker compose).
    Uses real HTTP calls — no mocking.
    """

    @pytest.fixture
    def base_url(self):
        """Service URL for integration tests. Override via env var if needed."""
        import os
        return os.getenv("TEST_SERVICE_URL", "http://localhost:8000")

    def test_health_returns_200(self, base_url):
        import httpx

        response = httpx.get(f"{base_url}/health")

        assert response.status_code == 200
        assert response.json()["status"] == "healthy"
