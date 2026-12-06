import pytest
from httpx import ASGITransport, AsyncClient

from app.config import Settings, get_settings
from app.main import app
from app.core.rate_limit import rate_limiter


TEST_API_KEY = "lucifer-test-key-never-use-in-production"


@pytest.fixture(autouse=True)
def reset_settings_cache():
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


async def make_client() -> AsyncClient:
    await rate_limiter.reset()
    transport = ASGITransport(app=app)
    return AsyncClient(transport=transport, base_url="http://test")


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_health_endpoint_remains_public() -> None:
    async with await make_client() as client:
        response = await client.get("/health")

    assert response.status_code == 200
    assert response.json()["status"] == "healthy"


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_stream_endpoint_rejects_missing_credentials(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)

    async with await make_client() as client:
        response = await client.post(
            "/v1/intelligence/stream",
            json={"messages": [{"role": "user", "content": "Hello Lucifer"}]},
        )

    assert response.status_code == 401
    assert response.headers["www-authenticate"] == "Bearer"


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_stream_endpoint_rejects_invalid_credentials(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)

    async with await make_client() as client:
        response = await client.post(
            "/v1/intelligence/stream",
            headers={"Authorization": "Bearer incorrect-key"},
            json={"messages": [{"role": "user", "content": "Hello Lucifer"}]},
        )

    assert response.status_code == 401


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_stream_endpoint_accepts_valid_credentials(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)

    async with await make_client() as client:
        async with client.stream(
            "POST",
            "/v1/intelligence/stream",
            headers={"Authorization": f"Bearer {TEST_API_KEY}"},
            json={"messages": [{"role": "user", "content": "Hello Lucifer"}]},
        ) as response:
            body = "".join([chunk async for chunk in response.aiter_text()])

    assert response.status_code == 200
    assert response.headers["x-lucifer-provider"] == "lucifer-mock"
    assert "Hello Lucifer" in body
    assert "simulated response" in body


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_stream_endpoint_fails_closed_without_server_key(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(
        "app.core.security.get_settings",
        lambda: Settings(_env_file=None),
    )

    async with await make_client() as client:
        response = await client.post(
            "/v1/intelligence/stream",
            headers={"Authorization": f"Bearer {TEST_API_KEY}"},
            json={"messages": [{"role": "user", "content": "Hello Lucifer"}]},
        )

    assert response.status_code == 503


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_stream_endpoint_rejects_missing_user_message(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)

    async with await make_client() as client:
        response = await client.post(
            "/v1/intelligence/stream",
            headers={"Authorization": f"Bearer {TEST_API_KEY}"},
            json={"messages": [{"role": "assistant", "content": "Hello"}]},
        )

    assert response.status_code == 422


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_unauthenticated_requests_do_not_consume_rate_limit(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)
    monkeypatch.setenv("LUCIFER_RATE_LIMIT_REQUESTS_PER_WINDOW", "1")
    monkeypatch.setenv("LUCIFER_RATE_LIMIT_WINDOW_SECONDS", "60")

    async with await make_client() as client:
        for _ in range(3):
            response = await client.post(
                "/v1/intelligence/stream",
                headers={"Authorization": "Bearer incorrect-key"},
                json={"messages": [{"role": "user", "content": "Hello"}]},
            )
            assert response.status_code == 401

        valid_response = await client.post(
            "/v1/intelligence/stream",
            headers={"Authorization": f"Bearer {TEST_API_KEY}"},
            json={"messages": [{"role": "user", "content": "Hello Lucifer"}]},
        )

    assert valid_response.status_code == 200


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_authenticated_endpoint_enforces_rate_limit(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)
    monkeypatch.setenv("LUCIFER_RATE_LIMIT_REQUESTS_PER_WINDOW", "1")
    monkeypatch.setenv("LUCIFER_RATE_LIMIT_WINDOW_SECONDS", "60")

    async with await make_client() as client:
        headers = {"Authorization": f"Bearer {TEST_API_KEY}"}
        payload = {"messages": [{"role": "user", "content": "Hello Lucifer"}]}

        first_response = await client.post(
            "/v1/intelligence/stream",
            headers=headers,
            json=payload,
        )
        second_response = await client.post(
            "/v1/intelligence/stream",
            headers=headers,
            json=payload,
        )

    assert first_response.status_code == 200
    assert second_response.status_code == 429
    assert second_response.headers.get("retry-after") is not None


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_v2_stream_endpoint_rejects_missing_credentials(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)

    async with await make_client() as client:
        response = await client.post(
            "/v2/intelligence/stream",
            json={"messages": [{"role": "user", "content": "Hello Lucifer"}]},
        )

    assert response.status_code == 401


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_v2_stream_endpoint_emits_ordered_sse_events(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)

    async with await make_client() as client:
        async with client.stream(
            "POST",
            "/v2/intelligence/stream",
            headers={"Authorization": f"Bearer {TEST_API_KEY}"},
            json={"messages": [{"role": "user", "content": "Hello Lucifer"}]},
        ) as response:
            body = "".join([chunk async for chunk in response.aiter_text()])

    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/event-stream")
    assert response.headers["x-lucifer-provider"] == "lucifer-mock"

    events = [
        line.removeprefix("event: ")
        for line in body.splitlines()
        if line.startswith("event: ")
    ]

    assert events[0] == "start"
    assert "delta" in events
    assert events[-1] == "complete"


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_v2_stream_endpoint_returns_safe_provider_error(
    monkeypatch: pytest.MonkeyPatch,
    caplog: pytest.LogCaptureFixture,
) -> None:
    from app.main import provider as original_provider

    caplog.set_level("INFO", logger="lucifer.intelligence")

    class FailingProvider:
        provider_id = "test-failing-provider"

        async def generate(self, request):
            raise RuntimeError("Private internal provider details")
            yield ""

    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)
    monkeypatch.setattr("app.main.provider", FailingProvider())

    try:
        async with await make_client() as client:
            async with client.stream(
                "POST",
                "/v2/intelligence/stream",
                headers={"Authorization": f"Bearer {TEST_API_KEY}"},
                json={"messages": [{"role": "user", "content": "Hello Lucifer"}]},
            ) as response:
                body = "".join([chunk async for chunk in response.aiter_text()])
    finally:
        monkeypatch.setattr("app.main.provider", original_provider)

    assert response.status_code == 200
    assert "event: start" in body
    assert "event: error" in body
    assert "internal_error" in body
    assert "Private internal provider details" not in body
    assert "Private internal provider details" not in caplog.text
    failure_records = [
        record for record in caplog.records
        if record.name == "lucifer.intelligence"
        and record.getMessage() == "Intelligence stream failed"
    ]
    assert len(failure_records) == 1
    assert failure_records[0].failure_type == "RuntimeError"
    assert failure_records[0].outcome == "internal_error"


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_v2_endpoint_enforces_rate_limit(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)
    monkeypatch.setenv("LUCIFER_RATE_LIMIT_REQUESTS_PER_WINDOW", "1")
    monkeypatch.setenv("LUCIFER_RATE_LIMIT_WINDOW_SECONDS", "60")

    async with await make_client() as client:
        headers = {"Authorization": f"Bearer {TEST_API_KEY}"}
        payload = {
            "messages": [{"role": "user", "content": "Hello Lucifer"}]
        }

        first_response = await client.post(
            "/v2/intelligence/stream",
            headers=headers,
            json=payload,
        )
        second_response = await client.post(
            "/v2/intelligence/stream",
            headers=headers,
            json=payload,
        )

    assert first_response.status_code == 200
    assert second_response.status_code == 429
    assert second_response.headers.get("retry-after") is not None


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_v2_provider_timeout_returns_sse_error(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from app.core.provider_execution import ProviderExecutionController

    class SlowProvider:
        provider_id = "test-slow-provider"

        async def generate(self, request):
            import asyncio
            await asyncio.sleep(0.1)
            yield "This should never arrive."

    class FastExecutionController(ProviderExecutionController):
        def __init__(self, provider):
            super().__init__(
                provider,
                execution_timeout_seconds=0.02,
                idle_timeout_seconds=1,
                cleanup_timeout_seconds=0.02,
            )

    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)
    monkeypatch.setattr("app.main.provider", SlowProvider())
    monkeypatch.setattr(
        "app.main.ProviderExecutionController",
        FastExecutionController,
    )

    async with await make_client() as client:
        async with client.stream(
            "POST",
            "/v2/intelligence/stream",
            headers={"Authorization": f"Bearer {TEST_API_KEY}"},
            json={"messages": [{"role": "user", "content": "Test timeout"}]},
        ) as response:
            body = "".join([chunk async for chunk in response.aiter_text()])

    assert response.status_code == 200
    assert "event: start" in body
    assert "event: error" in body
    assert "execution_timeout" in body
    assert "event: complete" not in body
    assert "This should never arrive." not in body


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_v2_client_disconnect_closes_provider(
    monkeypatch: pytest.MonkeyPatch,
    caplog: pytest.LogCaptureFixture,
) -> None:
    import asyncio

    caplog.set_level("INFO", logger="lucifer.intelligence")

    from app.main import stream_intelligence_v2
    from app.schemas import ConversationMessage, IntelligenceRequest

    class DisconnectProvider:
        provider_id = "test-disconnect-provider"

        def __init__(self):
            self.closed = False

        async def generate(self, request):
            try:
                yield "First chunk"
                await asyncio.Event().wait()
            finally:
                self.closed = True

    provider = DisconnectProvider()
    monkeypatch.setattr("app.main.provider", provider)

    request = IntelligenceRequest(
        messages=[
            ConversationMessage(role="user", content="Test disconnect")
        ]
    )

    response = await stream_intelligence_v2(request)
    stream = response.body_iterator

    assert "event: start" in await anext(stream)
    assert "event: delta" in await anext(stream)

    await stream.aclose()

    assert provider.closed
    cancellation_records = [
        record for record in caplog.records
        if record.name == "lucifer.intelligence"
        and record.getMessage() == "Intelligence stream cancelled"
    ]
    assert len(cancellation_records) == 1
    assert cancellation_records[0].outcome == "cancelled"
    assert "Test disconnect" not in caplog.text


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_v2_success_telemetry_excludes_private_content(
    monkeypatch: pytest.MonkeyPatch,
    caplog: pytest.LogCaptureFixture,
) -> None:
    private_prompt = "PRIVATE_PROMPT_MARKER_7f91c2"
    caplog.set_level("INFO", logger="lucifer.intelligence")
    monkeypatch.setenv("LUCIFER_API_KEY", TEST_API_KEY)

    async with await make_client() as client:
        response = await client.post(
            "/v2/intelligence/stream",
            headers={"Authorization": f"Bearer {TEST_API_KEY}"},
            json={"messages": [{"role": "user", "content": private_prompt}]},
        )

    assert response.status_code == 200
    assert "event: complete" in response.text
    assert private_prompt not in caplog.text
    assert TEST_API_KEY not in caplog.text

    records = [
        record for record in caplog.records
        if record.name == "lucifer.intelligence"
    ]
    finished = [
        record for record in records
        if record.getMessage() == "Intelligence stream finished"
    ]

    assert len(finished) == 1
    assert finished[0].outcome == "completed"
    assert finished[0].provider_id == "lucifer-mock"
    assert finished[0].duration_ms >= 0
