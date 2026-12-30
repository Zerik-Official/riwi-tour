"""FastAPI application factory and the ASGI entry point (`app.main:app`)."""

from collections.abc import Awaitable, Callable

from fastapi import FastAPI, Request, Response
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.assistant.knowledge import KnowledgeBase
from app.assistant.knowledge_file import load_knowledge_base
from app.assistant.prompt import load_prompt_bundle
from app.assistant.provider import AssistantProvider, FakeProvider
from app.assistant.router import router as assistant_router
from app.assistant.service import AssistantService
from app.core.config import Settings, get_settings
from app.core.errors import register_error_handlers
from app.core.logs import configure_logging


def create_app(
    settings: Settings | None = None,
    provider: AssistantProvider | None = None,
    knowledge: KnowledgeBase | None = None,
) -> FastAPI:
    """Build the application.

    The prompt and the knowledge are loaded here, so a broken file stops the
    service at startup instead of failing on the first question.
    """
    configure_logging()
    settings = settings or get_settings()
    prompt = load_prompt_bundle(settings.prompts_dir, settings.prompt_version)

    app = FastAPI(title="RIWI Tour backend", version="0.1.0")
    app.state.settings = settings
    app.state.assistant_service = AssistantService(
        prompt=prompt,
        knowledge=knowledge or load_knowledge_base(settings.knowledge_file),
        provider=provider or FakeProvider(),
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.allowed_origins,
        allow_methods=["GET", "POST"],
        allow_headers=["Content-Type"],
    )
    register_error_handlers(app)

    @app.middleware("http")
    async def limit_body_size(
        request: Request, call_next: Callable[[Request], Awaitable[Response]]
    ) -> Response:
        declared = request.headers.get("content-length")
        if declared and declared.isdigit() and int(declared) > settings.max_request_bytes:
            return JSONResponse(
                status_code=413,
                content={"code": "payload_too_large", "message": "The request body is too large."},
            )
        return await call_next(request)

    @app.get("/health", tags=["health"])
    async def health() -> dict[str, str]:
        """Report that the service is up and which prompt it serves."""
        return {"status": "ok", "prompt_version": prompt.version}

    app.include_router(assistant_router)
    return app


app = create_app()
