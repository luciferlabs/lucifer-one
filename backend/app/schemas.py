from typing import Literal

from pydantic import BaseModel, Field, field_validator


class ConversationMessage(BaseModel):
    role: Literal["system", "user", "assistant"]
    content: str = Field(min_length=1, max_length=20000)

    @field_validator("content")
    @classmethod
    def content_must_not_be_blank(cls, value: str) -> str:
        if not value.strip():
            raise ValueError("Message content cannot be blank.")
        return value


class IntelligenceRequest(BaseModel):
    messages: list[ConversationMessage] = Field(
        min_length=1,
        max_length=100,
    )

    @field_validator("messages")
    @classmethod
    def require_user_message(
        cls,
        messages: list[ConversationMessage],
    ) -> list[ConversationMessage]:
        if not any(message.role == "user" for message in messages):
            raise ValueError("At least one user message is required.")
        return messages
