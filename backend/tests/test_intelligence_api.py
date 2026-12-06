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
