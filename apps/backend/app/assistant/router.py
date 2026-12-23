"""HTTP routes of the assistant."""

from fastapi import APIRouter, Request, status
from fastapi.responses import JSONResponse

from app.assistant.schemas import ChatRequest, ChatResponse
from app.assistant.service import AssistantService, AssistantUnavailableError

router = APIRouter(prefix="/assistant", tags=["assistant"])


@router.post(
    "/chat",
    response_model=ChatResponse,
    responses={503: {"description": "The assistant is unavailable; the body carries a safe text."}},
)
async def chat(payload: ChatRequest, request: Request) -> ChatResponse | JSONResponse:
    """Answer a visitor question with validated knowledge or a fixed message."""
    service: AssistantService = request.app.state.assistant_service
    try:
        return await service.chat(payload)
    except AssistantUnavailableError as exc:
        return JSONResponse(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            content={
                "code": "assistant_unavailable",
                "message": "The assistant is unavailable.",
                "text": exc.text,
                "language": exc.language.value,
                "action": exc.action.value if exc.action else None,
                "prompt_version": service.prompt_version,
            },
        )
