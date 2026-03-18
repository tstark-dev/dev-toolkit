"""
Example unit tests demonstrating the dev-toolkit testing standard.

See: /srv/dev/tools/dev-toolkit/standards/testing.md

Key rules:
- Every test has @pytest.mark.unit
- No external service contact — all dependencies are mocked
- Use pytest-mock's `mocker` fixture, not unittest.mock directly
"""

import pytest


# ---------------------------------------------------------------------------
# Example: testing a pure function
# ---------------------------------------------------------------------------

def format_currency(amount: float, currency: str = "USD") -> str:
    """Example function under test."""
    symbols = {"USD": "$", "EUR": "€", "GBP": "£"}
    symbol = symbols.get(currency, currency)
    return f"{symbol}{amount:,.2f}"


@pytest.mark.unit
class TestFormatCurrency:
    def test_usd_formatting(self):
        assert format_currency(1234.5) == "$1,234.50"

    def test_eur_formatting(self):
        assert format_currency(1234.5, "EUR") == "€1,234.50"

    def test_unknown_currency_uses_code(self):
        assert format_currency(100, "JPY") == "JPY100.00"

    def test_zero_amount(self):
        assert format_currency(0) == "$0.00"


# ---------------------------------------------------------------------------
# Example: testing with mocked dependencies
# ---------------------------------------------------------------------------

class UserService:
    """Example service with an external dependency."""

    def __init__(self, repo):
        self.repo = repo

    def get_display_name(self, user_id: int) -> str:
        user = self.repo.find_by_id(user_id)
        if user is None:
            raise ValueError(f"User {user_id} not found")
        return f"{user['first_name']} {user['last_name']}"


@pytest.mark.unit
class TestUserService:
    def test_get_display_name(self, mocker):
        mock_repo = mocker.Mock()
        mock_repo.find_by_id.return_value = {
            "first_name": "Alice",
            "last_name": "Smith",
        }

        service = UserService(repo=mock_repo)
        result = service.get_display_name(42)

        assert result == "Alice Smith"
        mock_repo.find_by_id.assert_called_once_with(42)

    def test_get_display_name_user_not_found(self, mocker):
        mock_repo = mocker.Mock()
        mock_repo.find_by_id.return_value = None

        service = UserService(repo=mock_repo)

        with pytest.raises(ValueError, match="User 99 not found"):
            service.get_display_name(99)
