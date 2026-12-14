"""Settings, read from environment variables or a .env file.

The limits matter more than they look: an agent decides its own next step, so nothing but these numbers
stops a confused run from calling tools forever and spending money. Every one is checked in code (Day 8).
"""

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    # LLM
    anthropic_api_key: str = Field(default="", repr=False)
    llm_primary_model: str = "claude-sonnet-5-5"
    llm_fallback_model: str = "claude-haiku-5-5"

    # Limits for one investigation
    max_steps: int = Field(default=25, gt=0)
    max_tool_calls: int = Field(default=20, gt=0)
    max_cost_usd: float = Field(default=0.25, gt=0)
    investigation_timeout_s: int = Field(default=180, gt=0)
    tool_timeout_s: int = Field(default=15, gt=0)
    alert_dedup_window_s: int = Field(default=300, ge=0)

    # Telemetry backends. "replay" reads recorded JSON instead of calling them (Day 4).
    telemetry_mode: str = Field(default="live", pattern="^(live|replay)$")
    prometheus_url: str = "http://127.0.0.1:9090"
    jaeger_url: str = "http://127.0.0.1:16686"
    loki_url: str = "http://127.0.0.1:3100"

    # Storage (no Docker: SQLite file and Qdrant in local mode)
    checkpoint_db: str = "data/checkpoints.sqlite"
    qdrant_path: str = "data/qdrant"


def get_settings() -> Settings:
    return Settings()
