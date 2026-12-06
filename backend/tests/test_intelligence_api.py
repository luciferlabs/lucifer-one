import pytest
from httpx import ASGITransport, AsyncClient

from app.main import app


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_stream_endpoint_returns_response() -> None:
    transport = ASGITransport(app=app)

    async with AsyncClient(
        transport=transport,
        base_url="http://test",
    ) as client:
        async with client.stream(
            "POST",
            "/v1/intelligence/stream",
            json={
                "messages": [
                    {"role": "user", "content": "Hello Lucifer"}
                ]
            },
        ) as response:
            body = "".join([chunk async for chunk in response.aiter_text()])

    assert response.status_code == 200
    assert response.headers["x-lucifer-provider"] == "lucifer-mock"
    assert "Hello Lucifer" in body
    assert "simulated response" in body


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_stream_endpoint_rejects_missing_user_message() -> None:
    transport = ASGITransport(app=app)

    async with AsyncClient(
        transport=transport,
        base_url="http://test",
    ) as client:
        response = await client.post(
            "/v1/intelligence/stream",
            json={
                "messages": [
                    {"role": "assistant", "content": "Hello"}
                ]
            },
        )

    assert response.status_code == 422
