import asyncio
from collections.abc import AsyncIterator

from app.providers.base import AIProvider
from app.schemas import IntelligenceRequest


class MockAIProvider(AIProvider):
    """Deterministic provider for development and integration testing."""

    @property
    def provider_id(self) -> str:
        return "lucifer-mock"

    async def generate(
        self,
        request: IntelligenceRequest,
    ) -> AsyncIterator[str]:
        user_messages = [
            message.content
            for message in request.messages
            if message.role == "user"
        ]

        latest_message = user_messages[-1]
        normalized = latest_message.casefold().strip()

        if any(
            phrase in normalized
            for phrase in (
                "what did i just ask",
                "what did i ask you",
                "what was my last question",
            )
        ):
            if len(user_messages) >= 2:
                previous_message = user_messages[-2]
                response = (
                    f"Your previous message was: "
                    f'"{previous_message}"'
                )
            else:
                response = (
                    "This conversation does not contain an earlier "
                    "user message for me to recall."
                )
        else:
            response = (
                "Lucifer One's intelligence gateway is connected. "
                f'I received your message: "{latest_message}". '
                f"I can currently see {len(request.messages)} "
                "messages in this conversation. "
                "This is a simulated response, not a live AI model."
            )

        chunk_size = 16

        for offset in range(0, len(response), chunk_size):
            await asyncio.sleep(0.02)
            yield response[offset : offset + chunk_size]
