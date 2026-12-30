"""Re-exports the declarative base and the models for Alembic and the app."""

from app.db.models import Base

__all__ = ["Base"]
