"""Tests of the safe answer (issue #7)."""

import pytest

from app.assistant.fallback import DEFAULT_LANGUAGE, detect_language, fallback_answer


@pytest.mark.parametrize(
    ("question", "expected"),
    [
        ("¿Cuándo empiezan las becas?", "es"),
        ("How much does the program cost?", "en"),
        ("qué requisitos hay para entrar", "es"),
    ],
)
def test_language_is_detected_from_the_question(question, expected):
    assert detect_language(question) == expected


def test_unclear_question_uses_the_page_language():
    assert detect_language("ok", default="en") == "en"
    assert detect_language("👍", default="es") == "es"


def test_unsupported_page_language_falls_back_to_spanish():
    assert detect_language("ok", default="fr") == DEFAULT_LANGUAGE


def test_fallback_is_fixed_text_in_each_language():
    assert "canales oficiales" in fallback_answer("es")
    assert "official channel" in fallback_answer("en")


def test_fallback_never_claims_a_date_or_a_decision():
    for language in ("es", "en"):
        text = fallback_answer(language).lower()
        assert not any(char.isdigit() for char in text)
        assert "aceptad" not in text and "accepted" not in text


def test_unknown_language_gets_spanish():
    assert fallback_answer("fr") == fallback_answer("es")
