import asyncio
import math
import time
from collections import defaultdict, deque

from fastapi import HTTPException, Request, status

from app.config import get_settings


class SlidingWindowRateLimiter:
    def __init__(self) -> None:
        self._requests: dict[str, deque[float]] = defaultdict(deque)
        self._lock = asyncio.Lock()
        self._last_cleanup = time.monotonic()

    async def check(self, client_id: str) -> None:
        settings = get_settings()
        limit = settings.rate_limit_requests_per_window
        window = settings.rate_limit_window_seconds
        now = time.monotonic()
        cutoff = now - window

        async with self._lock:
            if now - self._last_cleanup >= window:
                for existing_id, existing_times in list(self._requests.items()):
                    while existing_times and existing_times[0] <= cutoff:
                        existing_times.popleft()
                    if not existing_times:
                        del self._requests[existing_id]
                self._last_cleanup = now

            timestamps = self._requests[client_id]

            while timestamps and timestamps[0] <= cutoff:
                timestamps.popleft()

            if len(timestamps) >= limit:
                retry_after = max(1, math.ceil(timestamps[0] + window - now))
                raise HTTPException(
                    status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                    detail="Rate limit exceeded. Please try again later.",
                    headers={"Retry-After": str(retry_after)},
                )

            timestamps.append(now)

    async def reset(self) -> None:
        async with self._lock:
            self._requests.clear()


rate_limiter = SlidingWindowRateLimiter()


async def enforce_rate_limit(request: Request) -> None:
    if request.client is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Unable to identify client connection.",
        )

    await rate_limiter.check(request.client.host)
