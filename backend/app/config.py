from functools import lru_cache
from pathlib import Path

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


BACKEND_DIRECTORY = Path(__file__).resolve().parents[1]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=BACKEND_DIRECTORY / ".env",
        env_file_encoding="utf-8",
        env_prefix="LUCIFER_",
        extra="ignore",
    )

    api_key: SecretStr | None = None
    rate_limit_requests_per_window: int = Field(default=30, ge=1, le=10000)
    rate_limit_window_seconds: int = Field(default=60, ge=1, le=3600)
    provider_execution_timeout_seconds: int = Field(default=90, ge=1, le=600)
    provider_idle_timeout_seconds: int = Field(default=30, ge=1, le=180)
    provider_cleanup_timeout_seconds: int = Field(default=5, ge=1, le=30)


@lru_cache
def get_settings() -> Settings:
    return Settings()
