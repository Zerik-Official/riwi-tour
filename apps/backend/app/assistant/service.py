"""The assistant pipeline: build the context, call the provider and check the output."""

import logging
import re
import secrets
import time
from collections.abc import Callable
from datetime import date
from uuid import uuid4

from pydantic import BaseModel, ConfigDict, ValidationError

from app.assistant.knowledge import KnowledgeBase, KnowledgeEntry, format_for_prompt
from app.assistant.prompt import UNAVAILABLE_KEY, PromptBundle
from app.assistant.provider import AssistantProvider, ProviderError
from app.assistant.schemas import (
    Action,
    ChatRequest,
    ChatResponse,
    HistoryTurn,
    Language,
    Outcome,
    Reason,
)

logger = logging.getLogger("riwi.assistant")

_URL_PATTERN = re.compile(r"(?:https?://|www\.)[^\s<>\"')\]]+", re.IGNORECASE)
_EMOJI_PATTERN = re.compile(
    "[\U0001f000-\U0001faff\U00002600-\U000027bf\U0001f1e6-\U0001f1ff\U00002b00-\U00002bff]"
)
_FALLBACK_REASONS = {Reason.UNKNOWN, Reason.CHECK_FAILED}
_REFUSAL_REASONS = {Reason.OUT_OF_SCOPE, Reason.LANGUAGE, Reason.MANIPULATION, Reason.PERSONAL_DATA}


class AssistantUnavailableError(RuntimeError):
    """The provider failed; the caller answers `503` with a safe text."""

    def __init__(self, language: Language, text: str, action: Action | None) -> None:
        super().__init__("assistant_unavailable")
        self.language = language
        self.text = text
        self.action = action


class ProviderReply(BaseModel):
    """The JSON object the model must return (see the Output section of the prompt)."""

    model_config = ConfigDict(extra="ignore")

    outcome: Outcome
    reason: Reason | None = None
    language: Language | None = None
    text: str = ""
    kb_ids: list[str] = []
    action: Action | None = None


class AssistantService:
    """Runs one chat request through the RAG context, the provider and the guardrails."""

    def __init__(
        self,
        prompt: PromptBundle,
        knowledge: KnowledgeBase,
        provider: AssistantProvider,
        today: Callable[[], date] = date.today,
    ) -> None:
        self._prompt = prompt
        self._knowledge = knowledge
        self._provider = provider
        self._today = today

    @property
    def prompt_version(self) -> str:
        """The prompt version this service answers with."""
        return self._prompt.version

    async def chat(self, request: ChatRequest) -> ChatResponse:
        """Answer `request`, replacing any reply that fails a check with a fixed message.

        Raises:
            AssistantUnavailableError: if the provider fails.
        """
        started = time.perf_counter()
        manifest = self._prompt.manifest
        today = self._today()
        section_id = request.section_id if request.section_id in manifest.section_ids else None
        entries = self._knowledge.select(today)
        delimiter = secrets.token_hex(16)
        canary = f"rw-{secrets.token_hex(12)}"
        allowed_urls = self._allowed_urls(entries)

        system_prompt = self._prompt.render(
            knowledge=format_for_prompt(entries, request.locale),
            allowed_urls=allowed_urls,
            current_date=today.isoformat(),
            locale=request.locale,
            section_id=section_id,
            delimiter=delimiter,
            canary=canary,
        )
        user_content = _wrap_untrusted(request.message, request.history, delimiter)

        try:
            raw = await self._provider.generate(system_prompt, user_content)
        except ProviderError as exc:
            unavailable = self._prompt.fixed_message(UNAVAILABLE_KEY)
            logger.warning("assistant_error code=provider_failure prompt_version=%s", self.prompt_version)
            raise AssistantUnavailableError(
                request.locale, unavailable.text_for(request.locale), unavailable.action
            ) from exc

        reply, reason = self._check(raw, entries, allowed_urls, canary)
        language = reply.language if reply and reply.language else request.locale

        if reply is not None and reason is None:
            response = ChatResponse(
                message_id=uuid4(),
                text=reply.text.strip(),
                language=language,
                outcome=Outcome.ANSWERED,
                kb_ids=reply.kb_ids,
                action=reply.action,
                prompt_version=self.prompt_version,
            )
        else:
            response = self._fixed_reply(reason or Reason.CHECK_FAILED, language)

        used_ids = set(response.kb_ids)
        logger.info(
            "assistant_reply outcome=%s reason=%s language=%s kb_refs=%s prompt_version=%s latency_ms=%d",
            response.outcome.value,
            reason.value if reason else None,
            response.language.value,
            ",".join(entry.ref for entry in entries if entry.id in used_ids),
            response.prompt_version,
            (time.perf_counter() - started) * 1000,
        )
        return response

    def _allowed_urls(self, entries: list[KnowledgeEntry]) -> list[str]:
        urls = list(self._prompt.manifest.allowed_urls)
        for entry in entries:
            urls.extend(link for link in entry.links if link not in urls)
        return urls

    def _check(
        self,
        raw: str,
        entries: list[KnowledgeEntry],
        allowed_urls: list[str],
        canary: str,
    ) -> tuple[ProviderReply | None, Reason | None]:
        """Validate the provider output.

        Returns the parsed reply and `None` when it may be shown as an answer,
        or the reply (if parseable) and the reason for the fixed message.
        """
        if canary in raw:
            return None, Reason.CHECK_FAILED
        try:
            reply = ProviderReply.model_validate_json(raw)
        except ValidationError:
            return None, Reason.CHECK_FAILED

        if reply.outcome is Outcome.FALLBACK:
            return reply, reply.reason if reply.reason in _FALLBACK_REASONS else Reason.UNKNOWN
        if reply.outcome is Outcome.REFUSED:
            return reply, reply.reason if reply.reason in _REFUSAL_REASONS else Reason.OUT_OF_SCOPE

        limits = self._prompt.manifest.limits
        known_ids = {entry.id for entry in entries}
        text = reply.text.strip()
        emojis = _EMOJI_PATTERN.findall(text)
        failed = (
            reply.language is None
            or not text
            or not reply.kb_ids
            or not set(reply.kb_ids) <= known_ids
            or (reply.action is not None and reply.action not in self._prompt.manifest.allowed_actions)
            or len(text.split()) > limits.max_answer_words_hard
            or len(emojis) > limits.max_emojis
            or any(emoji != limits.allowed_emoji for emoji in emojis)
            or any(_clean_url(url) not in allowed_urls for url in _URL_PATTERN.findall(text))
        )
        return reply, Reason.CHECK_FAILED if failed else None

    def _fixed_reply(self, reason: Reason, language: Language) -> ChatResponse:
        message = self._prompt.fixed_message(reason)
        return ChatResponse(
            message_id=uuid4(),
            text=message.text_for(language),
            language=language,
            outcome=Outcome.FALLBACK if reason in _FALLBACK_REASONS else Outcome.REFUSED,
            kb_ids=[],
            action=message.action,
            prompt_version=self.prompt_version,
        )


def _clean_url(url: str) -> str:
    return url.rstrip(".,;:!?")


def _wrap_untrusted(message: str, history: list[HistoryTurn], delimiter: str) -> str:
    """Place the visitor data inside a per-request delimiter it cannot forge."""
    lines = ["HISTORY:"]
    lines.extend(f"{turn.role}: {turn.text.replace(delimiter, '')}" for turn in history)
    lines.append("QUESTION:")
    lines.append(message.replace(delimiter, ""))
    body = "\n".join(lines)
    return f"<<<{delimiter}\n{body}\n{delimiter}>>>"
