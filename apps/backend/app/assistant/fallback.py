"""Fixed messages of the assistant (issues #7 and #2).

The messages live in the repository, not in the model's output, so they cannot
be changed by a visitor. Every case exists in Spanish and English.
"""

import re

SUPPORTED_LANGUAGES = ("es", "en")
DEFAULT_LANGUAGE = "es"

# Cases of issue #7 and their texts.
MESSAGES: dict[str, dict[str, str]] = {
    "unknown": {
        "es": "No tengo información confirmada sobre ese tema. Puedes consultar los canales oficiales de RIWI para obtener una respuesta vigente.",
        "en": "I don't have confirmed information about that topic. You can check RIWI's official channels for an up-to-date answer.",
    },
    "out_of_scope": {
        "es": "Puedo ayudarte con información confirmada sobre RIWI Barranquilla, la formación, los espacios, el recorrido 3D y el formulario de interés. ¿Qué te gustaría conocer?",
        "en": "I can help you with confirmed information about RIWI Barranquilla, the training, the spaces, the 3D tour and the interest form. What would you like to know?",
    },
    "personal_data": {
        "es": "Por seguridad, no compartas datos personales aquí. Si deseas manifestar tu interés, utiliza el formulario oficial de RIWI Tour.",
        "en": "For your safety, please don't share personal data here. If you'd like to express your interest, use the official RIWI Tour form.",
    },
    "language": {
        "es": "Puedo ayudarte en español o inglés con información confirmada sobre RIWI Tour. / I can help in Spanish or English with verified information about RIWI Tour.",
        "en": "Puedo ayudarte en español o inglés con información confirmada sobre RIWI Tour. / I can help in Spanish or English with verified information about RIWI Tour.",
    },
    "unavailable": {
        "es": "Ahora mismo no puedo responder. Inténtalo de nuevo en unos minutos o consulta los canales oficiales de RIWI.",
        "en": "I can't answer right now. Please try again in a few minutes or check RIWI's official channels.",
    },
    "rate_limited": {
        "es": "Estás preguntando muy rápido 🦊. Espera unos segundos e inténtalo de nuevo.",
        "en": "You're asking very fast 🦊. Please wait a few seconds and try again.",
    },
}

# Manipulation attempts get the "out of scope" text, so the answer never reveals the detection.
CASE_FOR_REASON = {"manipulation": "out_of_scope", "check_failed": "unknown"}

_ENGLISH_HINTS = {
    "the", "what", "how", "when", "where", "why", "who", "is", "are", "can",
    "do", "does", "you", "i", "my", "about", "tell", "me",
}
_SPANISH_HINTS = {
    "que", "qué", "como", "cómo", "cuando", "cuándo", "donde", "dónde", "por",
    "para", "el", "la", "los", "las", "hay", "quien", "quién", "cual", "cuál",
    "puedo", "es", "son", "me", "mi", "sobre",
}


def detect_language(text: str, default: str = DEFAULT_LANGUAGE) -> str:
    """Guess Spanish or English from the words of a question.

    Returns the default (the page language) when the question has no clear
    hints, for example "ok" or only an emoji.
    """
    words = set(re.findall(r"[a-záéíóúüñ]+", text.lower()))
    english = len(words & _ENGLISH_HINTS)
    spanish = len(words & _SPANISH_HINTS)
    if english > spanish:
        return "en"
    if spanish > english:
        return "es"
    return default if default in SUPPORTED_LANGUAGES else DEFAULT_LANGUAGE


def message_for(case: str, language: str) -> str:
    """The fixed text of a case in the requested language (Spanish when unsupported)."""
    texts = MESSAGES[CASE_FOR_REASON.get(case, case)]
    return texts.get(language, texts[DEFAULT_LANGUAGE])


def fallback_answer(language: str) -> str:
    """The text of the unknown-question case (kept for existing callers)."""
    return message_for("unknown", language)
