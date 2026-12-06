import asyncio

import pytest
from fastapi import HTTPException

from app.config import Settings
from app.core import rate_limit


@pytest.fixture
def configured_limiter(monkeypatch):
    settings = Settings(
        _env_file=None,
        rate_limit_requests_per_window=3,
        rate_limit_window_seconds=10,
    )
    monkeypatch.setattr(rate_limit, "get_settings", lambda: settings)
    return rate_limit.SlidingWindowRateLimiter()


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_rejects_requests_after_limit(configured_limiter):
    for _ in range(3):
        await configured_limiter.check("192.0.2.1")

    with pytest.raises(HTTPException) as error:
        await configured_limiter.check("192.0.2.1")

    assert error.value.status_code == 429
    assert "Retry-After" in error.value.headers


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_allows_requests_after_window_expires(
    configured_limiter, monkeypatch
):
    clock = [100.0]
    monkeypatch.setattr(rate_limit.time, "monotonic", lambda: clock[0])

    for _ in range(3):
        await configured_limiter.check("192.0.2.1")

    clock[0] = 111.0

    await configured_limiter.check("192.0.2.1")


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_tracks_clients_independently(configured_limiter):
    for _ in range(3):
        await configured_limiter.check("192.0.2.1")

    await configured_limiter.check("192.0.2.2")


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_concurrent_requests_cannot_exceed_limit(configured_limiter):
    results = await asyncio.gather(
        *[
            configured_limiter.check("192.0.2.1")
            for _ in range(20)
        ],
        return_exceptions=True,
    )

    accepted = sum(result is None for result in results)
    rejected = sum(
        isinstance(result, HTTPException) and result.status_code == 429
        for result in results
    )

    assert accepted == 3
    assert rejected == 17


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_periodic_cleanup_removes_inactive_clients(
    configured_limiter, monkeypatch
):
    clock = [100.0]
    monkeypatch.setattr(rate_limit.time, "monotonic", lambda: clock[0])
    configured_limiter._last_cleanup = clock[0]

    await configured_limiter.check("192.0.2.10")
    assert "192.0.2.10" in configured_limiter._requests

    clock[0] = 111.0
    await configured_limiter.check("192.0.2.20")

    assert "192.0.2.10" not in configured_limiter._requests
    assert "192.0.2.20" in configured_limiter._requests
