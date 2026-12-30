"""Reading and validation of the knowledge document `docs/generals/riwi-knowledge-base.md`.

Run `python -m app.assistant.knowledge_file` from `apps/backend` to validate it.
"""

import re
import sys
from datetime import date
from pathlib import Path

from pydantic import ValidationError

from app.assistant.knowledge import EntryStatus, KnowledgeBase, KnowledgeEntry
from app.assistant.prompt import Manifest, load_prompt_bundle
from app.core.config import get_settings

EMPTY_CELL = "—"
_HEADING = re.compile(r"^#{1,6} +(.+?)\s*$", re.MULTILINE)
_ENTRY_TITLE = re.compile(r"KB-\d+")
_FIELD_ROW = re.compile(r"^\| *`(\w+)` *\|(.*)\|\s*$", re.MULTILINE)
_CODE_CELL = re.compile(r"`([^`]*)`")


class KnowledgeError(RuntimeError):
    """The knowledge document cannot be read. The service must not start."""

    def __init__(self, problems: list[str]) -> None:
        super().__init__("Invalid knowledge document:\n" + "\n".join(f"- {item}" for item in problems))
        self.problems = problems


def parse_entries(text: str) -> list[KnowledgeEntry]:
    """Read every entry of the document, whatever its status.

    Raises:
        KnowledgeError: if an entry is malformed or an id is repeated.
    """
    entries: list[KnowledgeEntry] = []
    problems: list[str] = []
    headings = list(_HEADING.finditer(text))
    for index, heading in enumerate(headings):
        end = headings[index + 1].start() if index + 1 < len(headings) else len(text)
        rows = _FIELD_ROW.findall(text[heading.end() : end])
        title_id = _ENTRY_TITLE.match(heading[1])
        if not title_id and not any(name == "id" for name, _ in rows):
            continue

        label = title_id[0] if title_id else heading[1]
        names = [name for name, _ in rows]
        repeated = sorted({name for name in names if names.count(name) > 1})
        if repeated:
            problems.append(f"{label}: repeated fields {', '.join(repeated)}")
            continue
        try:
            entry = KnowledgeEntry.model_validate(_to_values(rows))
        except ValidationError as exc:
            problems += [
                f"{label}: {'.'.join(map(str, error['loc']))}: {error['msg']}" for error in exc.errors()
            ]
            continue
        if entry.id != label:
            problems.append(f"{label}: the heading does not match the id {entry.id}")
        if any(entry.id == other.id for other in entries):
            problems.append(f"{entry.id}: the id is repeated")
        entries.append(entry)

    if not entries and not problems:
        problems.append("the document has no entries")
    if problems:
        raise KnowledgeError(problems)
    return entries


def find_problems(entries: list[KnowledgeEntry], manifest: Manifest, today: date) -> list[str]:
    """Return why the `approved` entries could not be published on `today`."""
    problems: list[str] = []
    for entry in entries:
        if entry.status is not EntryStatus.APPROVED:
            continue
        found: list[str] = []
        for name in ("question", "approved_answer_es", "approved_answer_en", "source", "reviewed_by"):
            if not (getattr(entry, name) or "").strip():
                found.append(f"{name} is empty")
        if entry.reviewed_at is None:
            found.append("reviewed_at is empty")
        if entry.topic not in manifest.allowed_topics:
            found.append(f"topic {entry.topic} is not in the prompt manifest")
        for link in entry.links:
            if link not in manifest.allowed_urls:
                found.append(f"link {link} is not an official URL of the prompt manifest")
        if entry.valid_from and entry.valid_until and entry.valid_from > entry.valid_until:
            found.append("valid_from is after valid_until")
        if entry.valid_until and entry.valid_until < today:
            found.append(f"expired on {entry.valid_until.isoformat()}")
        for name in ("approved_answer_es", "approved_answer_en"):
            words = len(getattr(entry, name).split())
            if words > manifest.limits.max_answer_words:
                found.append(f"{name} has {words} words, the limit is {manifest.limits.max_answer_words}")
        problems += [f"{entry.id}: {item}" for item in found]
    return problems


def load_knowledge_base(path: Path) -> KnowledgeBase:
    """Load the document at startup.

    Expired or incomplete entries do not stop the service: `KnowledgeBase.select`
    leaves them out of the prompt.

    Raises:
        KnowledgeError: if the document is missing or malformed.
    """
    return KnowledgeBase(_read_entries(path))


def _read_entries(path: Path) -> list[KnowledgeEntry]:
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as exc:
        raise KnowledgeError([f"cannot read {path}"]) from exc
    return parse_entries(text)


def _to_values(rows: list[tuple[str, str]]) -> dict[str, object]:
    values: dict[str, object] = {}
    for name, cell in rows:
        text = cell.strip()
        code = _CODE_CELL.fullmatch(text)
        text = code[1].strip() if code else text
        if text == EMPTY_CELL:
            text = ""
        if name == "links":
            values[name] = tuple(text.replace(",", " ").split())
        elif name in {"valid_from", "valid_until", "reviewed_at", "reviewed_by"}:
            values[name] = text or None
        else:
            values[name] = text
    return values


def main() -> int:
    """Validate the configured document and print the result. Return the exit code."""
    settings = get_settings()
    manifest = load_prompt_bundle(settings.prompts_dir, settings.prompt_version).manifest
    today = date.today()
    try:
        entries = _read_entries(settings.knowledge_file)
        problems = find_problems(entries, manifest, today)
    except KnowledgeError as exc:
        entries, problems = [], exc.problems
    if problems:
        print("The knowledge base has problems:", *problems, sep="\n- ", file=sys.stderr)
        return 1
    counts = ", ".join(
        f"{sum(entry.status is status for entry in entries)} {status.value}" for status in EntryStatus
    )
    print(f"Knowledge base OK: {len(entries)} entries ({counts})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
