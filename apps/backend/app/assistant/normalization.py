"""Normalization of untrusted visitor text before it is validated or sent to a model."""

import unicodedata

_KEPT_CONTROL_CHARS = {"\n", "\t"}


def normalize_text(value: str) -> str:
    """Return `value` in NFKC form without control or invisible format characters.

    Line breaks and tabs are kept; carriage returns become line breaks. Zero-width
    and other format characters (Unicode category `Cf`) are removed so hidden
    instructions cannot be split across invisible characters.
    """
    text = unicodedata.normalize("NFKC", value.replace("\r\n", "\n").replace("\r", "\n"))
    return "".join(
        char
        for char in text
        if char in _KEPT_CONTROL_CHARS or unicodedata.category(char) not in {"Cc", "Cf"}
    ).strip()
