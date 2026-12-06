from abc import ABC, abstractmethod
from collections.abc import AsyncIterator

from app.schemas import IntelligenceRequest


class AIProvider(ABC):
    """Common contract for all Lucifer AI providers."""

    @property
    @abstractmethod
    def provider_id(self) -> str:
        """Return the provider's stable identifier."""

    @abstractmethod
    async def generate(
        self,
        request: IntelligenceRequest,
    ) -> AsyncIterator[str]:
        """Generate a response as a stream of text chunks."""
        raise NotImplementedError
