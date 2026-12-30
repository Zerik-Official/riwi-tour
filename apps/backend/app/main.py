"""FastAPI application: health check and CORS. Tables come from the Alembic migrations."""

from fastapi import Depends, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.config import get_settings
from app.db.session import get_session


def create_app() -> FastAPI:
    settings = get_settings()
    application = FastAPI(title="RIWI Tour backend", version="0.1.0")

    application.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_credentials=True,
        allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE"],
        allow_headers=["Content-Type"],
    )

    @application.get("/health")
    def health(session: Session = Depends(get_session)) -> dict[str, str]:
        """Reports that the service answers and that the database is reachable (issue #26)."""
        try:
            session.execute(text("SELECT 1"))
        except SQLAlchemyError as error:
            raise HTTPException(
                status_code=503, detail={"status": "error", "database": "unreachable"}
            ) from error
        return {"status": "ok", "database": "ok"}

    return application


app = create_app()
