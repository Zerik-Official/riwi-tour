"""Service settings read from environment variables."""

from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parents[2]
REPO_DIR = BACKEND_DIR.parent.parent


class Settings(BaseSettings):
    """Runtime configuration of the backend.

    Values come from the environment or from an optional `.env` file next to
    `pyproject.toml`. Secrets never have defaults.
    """

    model_config = SettingsConfigDict(env_file=BACKEND_DIR / ".env", extra="ignore")

    app_env: Literal["development", "test", "production"] = "development"
    allowed_origins: list[str] = ["http://localhost:5173"]
    prompts_dir: Path = BACKEND_DIR / "prompts" / "assistant"
    prompt_version: str = "riwi-fox-v1"
    knowledge_file: Path = REPO_DIR / "docs" / "generals" / "riwi-knowledge-base.md"
    assistant_provider: Literal["fake"] = "fake"
    max_request_bytes: int = 8192


@lru_cache
def get_settings() -> Settings:
    """Return the process-wide settings instance."""
    return Settings()
