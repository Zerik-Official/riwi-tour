"""Migration checks.

Offline check: always runs, emits the SQL without connecting.
Online check: runs only when TEST_DATABASE_URL points to an empty PostgreSQL
database (PostgreSQL 15 or newer). It applies the migrations from scratch and
verifies that the database matches the models.
"""

import os
from pathlib import Path

import pytest
from alembic import command
from alembic.autogenerate import compare_metadata
from alembic.config import Config
from alembic.migration import MigrationContext
from sqlalchemy import create_engine

from app.db.models import Base

BACKEND_DIR = Path(__file__).resolve().parents[1]


def _config() -> Config:
    cfg = Config(str(BACKEND_DIR / "alembic.ini"))
    cfg.set_main_option("script_location", str(BACKEND_DIR / "migrations"))
    return cfg


def test_offline_migration_emits_sql(monkeypatch, capsys):
    monkeypatch.setenv("DATABASE_URL", "postgresql+psycopg://user:pass@localhost/offline")
    command.upgrade(_config(), "head", sql=True)
    out = capsys.readouterr().out
    assert "CREATE TABLE interested_coders" in out
    assert "CREATE TABLE catalog_revision" in out


@pytest.mark.skipif(
    not os.environ.get("TEST_DATABASE_URL"),
    reason="set TEST_DATABASE_URL to an empty PostgreSQL database to run this check",
)
def test_migrations_from_empty_database_match_models(monkeypatch):
    url = os.environ["TEST_DATABASE_URL"]
    monkeypatch.setenv("DATABASE_URL", url)
    cfg = _config()

    engine = create_engine(url)
    try:
        command.upgrade(cfg, "head")
        with engine.connect() as connection:
            context = MigrationContext.configure(connection)
            differences = compare_metadata(context, Base.metadata)
        assert differences == []

        command.downgrade(cfg, "base")
        command.upgrade(cfg, "head")
    finally:
        command.downgrade(cfg, "base")
        engine.dispose()
