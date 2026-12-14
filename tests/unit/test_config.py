import pytest
from pydantic import ValidationError

from rootcause.config import Settings


def test_defaults_match_the_documented_limits(monkeypatch):
    for name in ("MAX_STEPS", "MAX_TOOL_CALLS", "MAX_COST_USD", "TELEMETRY_MODE"):
        monkeypatch.delenv(name, raising=False)
    settings = Settings(_env_file=None)
    assert settings.max_steps == 25
    assert settings.max_tool_calls == 20
    assert settings.max_cost_usd == 0.25
    assert settings.telemetry_mode == "live"


def test_environment_overrides_defaults(monkeypatch):
    monkeypatch.setenv("MAX_TOOL_CALLS", "5")
    monkeypatch.setenv("TELEMETRY_MODE", "replay")
    settings = Settings(_env_file=None)
    assert settings.max_tool_calls == 5
    assert settings.telemetry_mode == "replay"


@pytest.mark.parametrize(
    ("name", "value"), [("MAX_STEPS", "0"), ("MAX_COST_USD", "-1"), ("TELEMETRY_MODE", "x")]
)
def test_nonsense_limits_are_refused(monkeypatch, name, value):
    monkeypatch.setenv(name, value)
    with pytest.raises(ValidationError):
        Settings(_env_file=None)


def test_api_key_is_hidden_from_repr(monkeypatch):
    monkeypatch.setenv("ANTHROPIC_API_KEY", "sk-test-not-real")
    assert "sk-test-not-real" not in repr(Settings(_env_file=None))
