"""Knowledge entries that may reach the prompt (issue #3)."""

from datetime import date
from enum import StrEnum

from pydantic import BaseModel, ConfigDict, Field

from app.assistant.schemas import Language


class EntryStatus(StrEnum):
    """Review state of a knowledge entry."""

    DRAFT = "draft"
    APPROVED = "approved"
    RETIRED = "retired"


class KnowledgeEntry(BaseModel):
    """One validated piece of knowledge with its traceability fields."""

    model_config = ConfigDict(extra="forbid", frozen=True)

    id: str = Field(pattern=r"^KB-\d{3,}$")
    version: int = Field(ge=1)
    topic: str
    question: str
    approved_answer_es: str
    approved_answer_en: str
    source: str = Field(min_length=1)
    status: EntryStatus
    valid_from: date | None = None
    valid_until: date | None = None
    reviewed_at: date | None = None
    reviewed_by: str | None = None
    links: tuple[str, ...] = ()

    @property
    def ref(self) -> str:
        """The id and version that trace a reply to the approved content, as `KB-003@2`."""
        return f"{self.id}@{self.version}"

    def is_eligible(self, today: date) -> bool:
        """Return whether the entry is approved, reviewed and valid on `today`."""
        return (
            self.status is EntryStatus.APPROVED
            and bool(self.reviewed_by)
            and self.reviewed_at is not None
            and bool(self.approved_answer_es.strip())
            and bool(self.approved_answer_en.strip())
            and (self.valid_from is None or self.valid_from <= today)
            and (self.valid_until is None or today <= self.valid_until)
        )

    def answer_for(self, language: Language) -> str:
        """Return the approved answer in `language`."""
        return self.approved_answer_es if language is Language.ES else self.approved_answer_en


class KnowledgeBase:
    """In-memory set of knowledge entries loaded at startup.

    Retrieval by relevance is not implemented yet: every eligible entry is
    returned, which issue #3 accepts while the knowledge stays small.
    """

    def __init__(self, entries: list[KnowledgeEntry] | None = None) -> None:
        self._entries = tuple(entries or ())

    def select(self, today: date) -> list[KnowledgeEntry]:
        """Return the entries that may be placed in the prompt on `today`."""
        return [entry for entry in self._entries if entry.is_eligible(today)]


def format_for_prompt(entries: list[KnowledgeEntry], language: Language) -> str:
    """Render entries for the KNOWLEDGE section of the prompt."""
    if not entries:
        return "No approved entries are available. Every on-topic question must return outcome fallback with reason unknown."
    blocks = []
    for entry in entries:
        lines = [
            f"[{entry.id} v{entry.version}] topic: {entry.topic}",
            f"question: {entry.question}",
            f"answer: {entry.answer_for(language)}",
            f"source: {entry.source}",
        ]
        if entry.valid_until:
            lines.append(f"valid_until: {entry.valid_until.isoformat()}")
        if entry.links:
            lines.append(f"links: {', '.join(entry.links)}")
        blocks.append("\n".join(lines))
    return "\n\n".join(blocks)
