import asyncio
import math
from collections.abc import AsyncIterator

from app.config import get_settings
from app.providers.base import AIProvider
from app.schemas import IntelligenceRequest


class ProviderExecutionError(Exception):
    """Base exception for controlled provider execution failures."""


class ProviderExecutionTimeout(ProviderExecutionError):
    """Raised when the total provider execution deadline expires."""


class ProviderIdleTimeout(ProviderExecutionError):
    """Raised when the provider stops producing chunks for too long."""


class ProviderCleanupError(ProviderExecutionError):
    """Raised when provider iterator cleanup fails."""


class ProviderExecutionController:
    """Controls provider streaming deadlines and iterator cleanup."""

    def __init__(
        self,
        provider: AIProvider,
        execution_timeout_seconds: float | None = None,
        idle_timeout_seconds: float | None = None,
        cleanup_timeout_seconds: float | None = None,
    ) -> None:
        settings = get_settings()

        self.provider = provider
        self.execution_timeout_seconds = (
            execution_timeout_seconds
            if execution_timeout_seconds is not None
            else settings.provider_execution_timeout_seconds
        )
        self.idle_timeout_seconds = (
            idle_timeout_seconds
            if idle_timeout_seconds is not None
            else settings.provider_idle_timeout_seconds
        )
        self.cleanup_timeout_seconds = (
            cleanup_timeout_seconds
            if cleanup_timeout_seconds is not None
            else settings.provider_cleanup_timeout_seconds
        )

        for name, value in (
            ("Execution timeout", self.execution_timeout_seconds),
            ("Idle timeout", self.idle_timeout_seconds),
            ("Cleanup timeout", self.cleanup_timeout_seconds),
        ):
            if not math.isfinite(value) or value <= 0:
                raise ValueError(f"{name} must be a finite positive value.")

    async def stream(
        self,
        request: IntelligenceRequest,
    ) -> AsyncIterator[str]:
        iterator = self.provider.generate(request).__aiter__()
        primary_error: BaseException | None = None

        try:
            execution_scope = asyncio.timeout(
                self.execution_timeout_seconds
            )

            try:
                async with execution_scope:
                    while True:
                        idle_scope = asyncio.timeout(
                            self.idle_timeout_seconds
                        )

                        try:
                            async with idle_scope:
                                chunk = await anext(iterator)
                        except StopAsyncIteration:
                            break
                        except TimeoutError as error:
                            if idle_scope.expired():
                                raise ProviderIdleTimeout(
                                    "The provider stopped producing response chunks."
                                ) from error
                            raise

                        if not isinstance(chunk, str):
                            raise ProviderExecutionError(
                                "The provider returned an invalid stream chunk."
                            )

                        yield chunk

            except TimeoutError as error:
                if execution_scope.expired():
                    raise ProviderExecutionTimeout(
                        "Provider execution exceeded its total time limit."
                    ) from error
                raise

        except BaseException as error:
            if not isinstance(error, GeneratorExit):
                primary_error = error
            raise

        finally:
            close = getattr(iterator, "aclose", None)

            if close is not None:
                cleanup_scope = asyncio.timeout(self.cleanup_timeout_seconds)

                try:
                    async with cleanup_scope:
                        await close()
                except Exception as cleanup_error:
                    if cleanup_scope.expired():
                        cleanup_failure = ProviderCleanupError(
                            "Provider iterator cleanup exceeded its time limit."
                        )
                    else:
                        cleanup_failure = ProviderCleanupError(
                            "Provider iterator cleanup failed."
                        )

                    if primary_error is None:
                        raise cleanup_failure from cleanup_error

                    primary_error.add_note(
                        f"Provider iterator cleanup also failed: {cleanup_failure} "
                        f"Underlying error: {type(cleanup_error).__name__}"
                    )
