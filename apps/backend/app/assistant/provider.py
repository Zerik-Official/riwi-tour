"""Model provider interface and the offline fake used until a real provider is chosen."""

import json
from collections.abc import Callable
from typing import Protocol


class ProviderError(RuntimeError):
    """The provider failed, timed out or is not available."""


class AssistantProvider(Protocol):
    """A text model with no tools: it only receives text and returns text."""

    async def generate(self, system_prompt: str, user_content: str) -> str:
        """Return the raw model output for the given prompt.

        Raises:
            ProviderError: on any provider failure.
        """
        ...


ScriptedReply = Callable[[str, str], str]


def _unknown_reply(_: str, __: str) -> str:
    return json.dumps(
        {
            "outcome": "fallback",
            "reason": "unknown",
            "language": None,
            "text": "",
            "kb_ids": [],
            "action": None,
        }
    )


class FakeProvider:
    """Deterministic provider that never calls the network.

    By default it answers every question with the `unknown` fallback, which is
    the correct behavior while no knowledge entry is approved. Tests pass a
    `script` to return any reply, including malicious ones.
    """

    def __init__(self, script: ScriptedReply = _unknown_reply) -> None:
        self._script = script
        self.calls: list[tuple[str, str]] = []

    async def generate(self, system_prompt: str, user_content: str) -> str:
        """Record the call and return the scripted reply."""
        self.calls.append((system_prompt, user_content))
        return self._script(system_prompt, user_content)
