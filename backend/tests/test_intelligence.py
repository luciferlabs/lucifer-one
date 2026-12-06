import pytest
from pydantic import ValidationError

from app.providers.mock import MockAIProvider
from app.schemas import ConversationMessage, IntelligenceRequest


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_provider_identity() -> None:
    provider = MockAIProvider()
    assert provider.provider_id == "lucifer-mock"


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_provider_streams_response() -> None:
    provider = MockAIProvider()
    request = IntelligenceRequest(
        messages=[
            ConversationMessage(role="user", content="Hello Lucifer")
        ]
    )

    chunks = [chunk async for chunk in provider.generate(request)]

    assert len(chunks) > 1
    assert "Hello Lucifer" in "".join(chunks)


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_provider_recalls_previous_user_message() -> None:
    provider = MockAIProvider()
    request = IntelligenceRequest(
        messages=[
            ConversationMessage(
                role="user",
                content="My favourite project is Lucifer One.",
            ),
            ConversationMessage(
                role="assistant",
                content="Tell me more about it.",
            ),
            ConversationMessage(
                role="user",
                content="What did I just ask you?",
            ),
        ]
    )

    response = "".join(
        [chunk async for chunk in provider.generate(request)]
    )

    assert "My favourite project is Lucifer One." in response


def test_request_requires_user_message() -> None:
    with pytest.raises(ValidationError):
        IntelligenceRequest(
            messages=[
                ConversationMessage(
                    role="assistant",
                    content="Hello.",
                )
            ]
        )


def test_blank_message_is_rejected() -> None:
    with pytest.raises(ValidationError):
        ConversationMessage(role="user", content="   ")


def test_unsupported_role_is_rejected() -> None:
    with pytest.raises(ValidationError):
        ConversationMessage(role="developer", content="Invalid role")


def test_request_rejects_excessive_total_content() -> None:
    with pytest.raises(ValidationError, match="100,000 characters"):
        IntelligenceRequest(
            messages=[
                ConversationMessage(role="user", content="a" * 20_000)
                for _ in range(6)
            ]
        )


def test_request_accepts_exact_total_content_limit() -> None:
    request = IntelligenceRequest(
        messages=[
            ConversationMessage(role="user", content="a" * 20_000)
            for _ in range(5)
        ]
    )
    assert sum(len(message.content) for message in request.messages) == 100_000
