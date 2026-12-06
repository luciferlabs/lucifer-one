import asyncio

import pytest

from app.core.provider_execution import (
    ProviderExecutionController,
    ProviderExecutionTimeout,
    ProviderIdleTimeout,
)
from app.providers.base import AIProvider
from app.schemas import ConversationMessage, IntelligenceRequest


class FakeProvider(AIProvider):
    def __init__(self, chunks=None, delay=0):
        self.chunks = chunks or ["Hello", " Lucifer"]
        self.delay = delay
        self.closed = False

    @property
    def provider_id(self):
        return "test-provider"

    async def generate(self, request):
        try:
            for chunk in self.chunks:
                if self.delay:
                    await asyncio.sleep(self.delay)
                yield chunk
        finally:
            self.closed = True


def make_request():
    return IntelligenceRequest(
        messages=[
            ConversationMessage(role="user", content="Hello")
        ]
    )


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_controller_streams_all_chunks():
    provider = FakeProvider()
    controller = ProviderExecutionController(
        provider,
        execution_timeout_seconds=2,
        idle_timeout_seconds=1,
    )

    chunks = [
        chunk async for chunk in controller.stream(make_request())
    ]

    assert chunks == ["Hello", " Lucifer"]
    assert provider.closed


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_controller_enforces_total_execution_timeout():
    provider = FakeProvider(delay=0.05)
    controller = ProviderExecutionController(
        provider,
        execution_timeout_seconds=0.02,
        idle_timeout_seconds=1,
    )

    with pytest.raises(ProviderExecutionTimeout):
        async for _ in controller.stream(make_request()):
            pass

    assert provider.closed


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_controller_enforces_idle_timeout():
    provider = FakeProvider(delay=0.1)
    controller = ProviderExecutionController(
        provider,
        execution_timeout_seconds=2,
        idle_timeout_seconds=0.02,
    )

    with pytest.raises(ProviderIdleTimeout):
        async for _ in controller.stream(make_request()):
            pass

    assert provider.closed


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_controller_propagates_external_cancellation():
    provider = FakeProvider(delay=0.05)
    controller = ProviderExecutionController(
        provider,
        execution_timeout_seconds=2,
        idle_timeout_seconds=1,
    )

    async def consume():
        async for _ in controller.stream(make_request()):
            pass

    task = asyncio.create_task(consume())

    await asyncio.sleep(0.01)
    task.cancel()

    with pytest.raises(asyncio.CancelledError):
        await task

    assert provider.closed


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_controller_closes_provider_after_normal_completion():
    provider = FakeProvider()
    controller = ProviderExecutionController(
        provider,
        execution_timeout_seconds=2,
        idle_timeout_seconds=1,
    )

    async for _ in controller.stream(make_request()):
        pass

    assert provider.closed


class ProviderTimeout(FakeProvider):
    async def generate(self, request):
        try:
            raise TimeoutError("Provider's own timeout")
            yield ""
        finally:
            self.closed = True


class CleanupFailureProvider(FakeProvider):
    async def generate(self, request):
        try:
            yield "Hello"
        finally:
            self.closed = True
            raise RuntimeError("Cleanup failed")


class InvalidChunkCleanupFailureProvider(FakeProvider):
    async def generate(self, request):
        try:
            yield 123
        finally:
            self.closed = True
            raise RuntimeError("Cleanup failed")


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_provider_timeout_is_not_misclassified():
    provider = ProviderTimeout()
    controller = ProviderExecutionController(
        provider,
        execution_timeout_seconds=2,
        idle_timeout_seconds=1,
    )

    with pytest.raises(TimeoutError, match="Provider's own timeout"):
        async for _ in controller.stream(make_request()):
            pass

    assert provider.closed


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_cleanup_failure_is_reported():
    from app.core.provider_execution import ProviderCleanupError

    provider = CleanupFailureProvider()
    controller = ProviderExecutionController(
        provider,
        execution_timeout_seconds=2,
        idle_timeout_seconds=1,
    )

    stream = controller.stream(make_request())
    assert await anext(stream) == "Hello"

    with pytest.raises(ProviderCleanupError, match="cleanup failed"):
        await stream.aclose()


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_original_error_survives_cleanup_failure():
    from app.core.provider_execution import ProviderExecutionError

    provider = InvalidChunkCleanupFailureProvider()
    controller = ProviderExecutionController(
        provider,
        execution_timeout_seconds=2,
        idle_timeout_seconds=1,
    )

    with pytest.raises(ProviderExecutionError) as captured:
        async for _ in controller.stream(make_request()):
            pass

    assert provider.closed
    assert any(
        "cleanup also failed" in note
        for note in getattr(captured.value, "__notes__", [])
    )


@pytest.mark.parametrize(
    "timeout",
    [0, -1, float("nan"), float("inf"), float("-inf")],
)
def test_invalid_execution_timeout_is_rejected(timeout):
    with pytest.raises(ValueError):
        ProviderExecutionController(
            FakeProvider(),
            execution_timeout_seconds=timeout,
            idle_timeout_seconds=1,
        )


@pytest.mark.parametrize(
    "timeout",
    [0, -1, float("nan"), float("inf"), float("-inf")],
)
def test_invalid_idle_timeout_is_rejected(timeout):
    with pytest.raises(ValueError):
        ProviderExecutionController(
            FakeProvider(),
            execution_timeout_seconds=1,
            idle_timeout_seconds=timeout,
        )


class HangingCleanupProvider(FakeProvider):
    def __init__(self):
        super().__init__()
        self.cleanup_started = False

    async def generate(self, request):
        try:
            yield "Hello"
        finally:
            self.cleanup_started = True
            await asyncio.sleep(10)


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_controller_enforces_cleanup_timeout():
    from app.core.provider_execution import ProviderCleanupError

    provider = HangingCleanupProvider()
    controller = ProviderExecutionController(
        provider,
        execution_timeout_seconds=2,
        idle_timeout_seconds=1,
        cleanup_timeout_seconds=0.02,
    )

    stream = controller.stream(make_request())
    assert await anext(stream) == "Hello"

    with pytest.raises(
        ProviderCleanupError,
        match="exceeded its time limit",
    ):
        await stream.aclose()

    assert provider.cleanup_started
