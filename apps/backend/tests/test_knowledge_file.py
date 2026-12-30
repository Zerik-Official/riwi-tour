"""Reading and validation of the knowledge document."""

from datetime import date

import pytest
from fastapi.testclient import TestClient

from app.assistant.knowledge import EntryStatus
from app.assistant.knowledge_file import (
    KnowledgeError,
    find_problems,
    load_knowledge_base,
    main,
    parse_entries,
)
from app.assistant.prompt import load_prompt_bundle
from app.assistant.provider import FakeProvider
from app.core.config import Settings, get_settings
from app.main import create_app

TODAY = date(2026, 12, 23)
SETTINGS = Settings(app_env="test", _env_file=None)
MANIFEST = load_prompt_bundle(SETTINGS.prompts_dir, SETTINGS.prompt_version).manifest


def entry_text(heading: str = "KB-001", **overrides: str) -> str:
    """Build the Markdown of one approved entry."""
    fields = {
        "id": "`KB-001`",
        "version": "1",
        "topic": "`riwi_identity`",
        "question": "¿Qué es RIWI?",
        "approved_answer_es": "Respuesta de prueba.",
        "approved_answer_en": "Test answer.",
        "source": "`file.ts`: `NAME`",
        "status": "`approved`",
        "valid_from": "—",
        "valid_until": "—",
        "reviewed_at": "2026-12-20",
        "reviewed_by": "Test reviewer",
        "links": "https://riwi.io/",
    } | overrides
    rows = "\n".join(f"| `{name}` | {value} |" for name, value in fields.items())
    return f"### {heading} — Title\n\n| Campo | Valor |\n| --- | --- |\n{rows}\n\n**Nota:** Internal note.\n"


def problems_of(**overrides: str) -> list[str]:
    return find_problems(parse_entries(entry_text(**overrides)), MANIFEST, TODAY)


def test_an_entry_is_read_with_its_types():
    [entry] = parse_entries("# Title\n\n" + entry_text() + "\n## Registro\n\n| Campo | Valor |\n")
    assert (entry.id, entry.version, entry.status) == ("KB-001", 1, EntryStatus.APPROVED)
    assert entry.source == "`file.ts`: `NAME`"
    assert entry.valid_until is None
    assert entry.reviewed_at == date(2026, 12, 20)
    assert entry.links == ("https://riwi.io/",)


def test_windows_line_endings_are_read():
    assert parse_entries(entry_text().replace("\n", "\r\n")) == parse_entries(entry_text())


@pytest.mark.parametrize(
    ("text", "expected"),
    [
        (entry_text(status="`published`"), "KB-001: status"),
        (entry_text(valid_until="Por definir"), "KB-001: valid_until"),
        (entry_text(source="—"), "KB-001: source"),
        (entry_text(extra="value"), "KB-001: extra"),
        (entry_text().replace("| `question` | ¿Qué es RIWI? |\n", ""), "KB-001: question"),
        (entry_text(heading="KB-002"), "KB-002: the heading does not match the id KB-001"),
        (entry_text() + entry_text(), "KB-001: the id is repeated"),
        (entry_text() + "| `version` | 2 |\n", "KB-001: repeated fields version"),
        ("# Title\n", "the document has no entries"),
    ],
)
def test_malformed_documents_are_rejected(text: str, expected: str):
    with pytest.raises(KnowledgeError, match=expected):
        parse_entries(text)


@pytest.mark.parametrize(
    ("overrides", "expected"),
    [
        ({"question": "—"}, "question is empty"),
        ({"approved_answer_es": "—"}, "approved_answer_es is empty"),
        ({"approved_answer_en": "—"}, "approved_answer_en is empty"),
        ({"reviewed_by": "—"}, "reviewed_by is empty"),
        ({"reviewed_at": "—"}, "reviewed_at is empty"),
        ({"topic": "`politics`"}, "topic politics"),
        ({"links": "https://example.com/"}, "link https://example.com/"),
        ({"valid_until": "2026-12-22"}, "expired on 2026-12-22"),
        ({"valid_from": "2027-02-01", "valid_until": "2027-01-01"}, "valid_from is after valid_until"),
        ({"approved_answer_es": "palabra " * 81}, "approved_answer_es has 81 words"),
    ],
)
def test_an_approved_entry_with_a_problem_is_reported(overrides: dict[str, str], expected: str):
    [problem] = problems_of(**overrides)
    assert problem.startswith(f"KB-001: {expected}")


def test_a_complete_entry_has_no_problems_until_its_last_valid_day():
    assert problems_of() == []
    assert problems_of(valid_until="2026-12-23") == []


@pytest.mark.parametrize("status", ["`draft`", "`retired`"])
def test_unpublished_entries_may_be_incomplete(status: str):
    assert problems_of(status=status, approved_answer_en="—", reviewed_by="—", valid_until="2020-01-01") == []


def test_only_approved_and_valid_entries_are_selected(tmp_path):
    path = tmp_path / "knowledge.md"
    path.write_text(
        entry_text()
        + entry_text(heading="KB-002", id="`KB-002`", status="`draft`")
        + entry_text(heading="KB-003", id="`KB-003`", status="`retired`")
        + entry_text(heading="KB-004", id="`KB-004`", valid_until="2026-12-22")
        + entry_text(heading="KB-005", id="`KB-005`", approved_answer_en="—"),
        encoding="utf-8",
    )
    assert [entry.id for entry in load_knowledge_base(path).select(TODAY)] == ["KB-001"]


def test_the_service_does_not_start_without_the_document(tmp_path):
    settings = Settings(app_env="test", knowledge_file=tmp_path / "missing.md", _env_file=None)
    with pytest.raises(KnowledgeError, match="cannot read"):
        create_app(settings=settings)


def test_the_repository_document_is_valid_and_reaches_the_prompt():
    entries = parse_entries(SETTINGS.knowledge_file.read_text(encoding="utf-8"))
    provider = FakeProvider()
    client = TestClient(create_app(settings=SETTINGS, provider=provider))
    response = client.post(
        "/assistant/chat", json={"message": "¿Cuánto dura la formación?", "locale": "es"}
    )
    assert response.status_code == 200
    system_prompt = provider.calls[0][0]
    for entry in entries:
        assert (f"[{entry.id} v" in system_prompt) is entry.is_eligible(date.today())


def test_the_command_reports_the_result(tmp_path, monkeypatch, capsys):
    path = tmp_path / "knowledge.md"
    monkeypatch.setenv("KNOWLEDGE_FILE", str(path))
    get_settings.cache_clear()
    try:
        path.write_text(entry_text(), encoding="utf-8")
        assert main() == 0
        assert "1 entries" in capsys.readouterr().out
        path.write_text(entry_text(reviewed_by="—"), encoding="utf-8")
        assert main() == 1
        assert "KB-001: reviewed_by is empty" in capsys.readouterr().err
    finally:
        get_settings.cache_clear()
