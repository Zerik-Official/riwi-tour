"""Public contract of `POST /assistant/chat` (issue #6)."""

from enum import StrEnum
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.assistant.normalization import normalize_text

MAX_MESSAGE_CHARS = 500
MAX_HISTORY_TURNS = 6
MAX_HISTORY_TURN_CHARS = 600


class Language(StrEnum):
    """Languages the assistant may answer in."""

    ES = "es"
    EN = "en"


class Outcome(StrEnum):
    """How a reply was produced."""

    ANSWERED = "answered"
    FALLBACK = "fallback"
    REFUSED = "refused"


class Reason(StrEnum):
    """Why a reply is a fallback or a refusal."""

    UNKNOWN = "unknown"
    CHECK_FAILED = "check_failed"
    OUT_OF_SCOPE = "out_of_scope"
    LANGUAGE = "language"
    MANIPULATION = "manipulation"
    PERSONAL_DATA = "personal_data"


class Action(StrEnum):
    """Frontend actions a reply may carry."""

    START_TOUR = "start_tour"
    GO_SPACES = "go_spaces"
    GO_ALIADOS = "go_aliados"
    OPEN_OFFICIAL_CHANNEL = "open_official_channel"


class HistoryTurn(BaseModel):
    """One previous turn of the conversation, treated as untrusted data."""

    model_config = ConfigDict(extra="forbid")

    role: Literal["user", "assistant"]
    text: Annotated[str, Field(min_length=1, max_length=MAX_HISTORY_TURN_CHARS)]

    @field_validator("text", mode="before")
    @classmethod
    def _normalize(cls, value: object) -> object:
        return normalize_text(value) if isinstance(value, str) else value


class ChatRequest(BaseModel):
    """A visitor question with the page context."""

    model_config = ConfigDict(extra="forbid")

    message: Annotated[str, Field(min_length=1, max_length=MAX_MESSAGE_CHARS)]
    locale: Language
    section_id: Annotated[str | None, Field(max_length=64)] = None
    history: Annotated[list[HistoryTurn], Field(max_length=MAX_HISTORY_TURNS)] = []
    visitor_uuid: UUID | None = None

    @field_validator("message", mode="before")
    @classmethod
    def _normalize(cls, value: object) -> object:
        return normalize_text(value) if isinstance(value, str) else value

    @field_validator("visitor_uuid")
    @classmethod
    def _require_uuid_v4(cls, value: UUID | None) -> UUID | None:
        if value is not None and value.version != 4:
            raise ValueError("visitor_uuid must be a UUID v4")
        return value


class ChatResponse(BaseModel):
    """The reply shown to the visitor."""

    message_id: UUID
    text: str
    language: Language
    outcome: Outcome
    kb_ids: list[str]
    action: Action | None
    prompt_version: str
