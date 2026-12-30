"""Application settings, read from environment variables or from a local .env file."""

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """All configuration of the backend. Secrets never have a default value."""

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    # PostgreSQL only: the data model (app/db/models.py) uses PostgreSQL types.
    database_url: str = "postgresql+psycopg://riwi:riwi@localhost:5432/riwi_tour"
    cors_origins: str = "http://localhost:5173"

    @property
    def cors_origin_list(self) -> list[str]:
        return [origin.strip() for origin in self.cors_origins.split(",") if origin.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
