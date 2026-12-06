import pytest
from httpx import ASGITransport, AsyncClient

from app.config import Settings, get_settings
from app.main import app


TEST_API_KEY = "lucifer-test-key-never-use-in-production"


@pytest.fixture(autouse=True)
def reset_settings_cache():
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


async def make_client() -> AsyncClient:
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
