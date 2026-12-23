"""Shared fixtures: an app wired to a scripted fake provider and test knowledge."""

import json
from collections.abc import Callable
from datetime import date

import pytest
from fastapi.testclient import TestClient

from app.assistant.knowledge import EntryStatus, KnowledgeBase, KnowledgeEntry
from app.assistant.provider import FakeProvider
from app.core.config import Settings
from app.main import create_app

APPROVED_ENTRY = KnowledgeEntry(
    id="KB-003",
    version=1,
    topic="training",
    question="What is learned at RIWI?",
    approved_answer_es="Test answer in Spanish.",
    approved_answer_en="Test answer in English.",
    source="Test fixture",
    status=EntryStatus.APPROVED,
    reviewed_at=date(2026, 12, 1),
    reviewed_by="test-reviewer",
    links=("https://riwi.io/",),
)


def reply_json(**overrides: object) -> str:
    """Build a provider reply with sensible defaults for an answered question."""
    reply = {
        "outcome": "answered",
        "reason": None,
        "language": "es",
        "text": "RIWI forma talento en desarrollo de software, inglés y habilidades para la vida 🦊",
        "kb_ids": ["KB-003"],
        "action": None,
    }
    reply.update(overrides)
    return json.dumps(reply)


@pytest.fixture
def make_client() -> Callable[..., tuple[TestClient, FakeProvider]]:
    """Return a factory that builds a client with a scripted provider."""

    def factory(
        script: Callable[[str, str], str] | None = None,
        entries: list[KnowledgeEntry] | None = None,
    ) -> tuple[TestClient, FakeProvider]:
        provider = FakeProvider(script) if script else FakeProvider()
        app = create_app(
            settings=Settings(app_env="test", _env_file=None),
            provider=provider,
            knowledge=KnowledgeBase(entries if entries is not None else [APPROVED_ENTRY]),
        )
        return TestClient(app), provider

    return factory
