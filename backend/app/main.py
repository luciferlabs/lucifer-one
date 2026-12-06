import asyncio
import json
import logging
import time

from fastapi import Depends, FastAPI
from fastapi.responses import StreamingResponse

from app.core.provider_execution import (
    ProviderExecutionController,
    ProviderExecutionError,
    ProviderExecutionTimeout,
    ProviderIdleTimeout,
)
from app.core.request_limits import RequestBodyLimitMiddleware
from app.core.rate_limit import enforce_rate_limit
from app.core.security import require_api_key
from app.providers.mock import MockAIProvider
from app.schemas import IntelligenceRequest


logger = logging.getLogger("lucifer.intelligence")

app = FastAPI(
    title="Lucifer Intelligence Backend",
    description="The secure intelligence service powering Lucifer One.",
    version="0.1.0",
)

app.add_middleware(RequestBodyLimitMiddleware)


@app.get("/health", tags=["System"])
async def health_check() -> dict[str, str]:
    return {
        "status": "healthy",
        "service": "lucifer-intelligence-backend",
        "version": "0.1.0",
    }


provider = MockAIProvider()


def sse_event(event: str, payload: dict) -> str:
    data = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
    return f"event: {event}\ndata: {data}\n\n"


@app.post(
    "/v1/intelligence/stream",
    tags=["Intelligence"],
    dependencies=[Depends(require_api_key), Depends(enforce_rate_limit)],
)
async def stream_intelligence(request: IntelligenceRequest) -> StreamingResponse:
    return StreamingResponse(
        provider.generate(request),
        media_type="text/plain; charset=utf-8",
        headers={
            "X-Lucifer-Provider": provider.provider_id,
            "Cache-Control": "no-cache",
            "X-Accel-Buffering": "no",
        },
    )


@app.post(
    "/v2/intelligence/stream",
    tags=["Intelligence"],
    dependencies=[Depends(require_api_key), Depends(enforce_rate_limit)],
)
async def stream_intelligence_v2(
    request: IntelligenceRequest,
) -> StreamingResponse:
    controller = ProviderExecutionController(provider)

    async def event_stream():
        execution_stream = controller.stream(request)
        started_at = time.perf_counter()
        outcome = "started"

        logger.info(
            "Intelligence stream started",
            extra={
                "provider_id": provider.provider_id,
                "outcome": outcome,
            },
        )

        try:
            yield sse_event(
                "start",
                {"provider": provider.provider_id},
            )

            try:
                async for chunk in execution_stream:
                    yield sse_event("delta", {"text": chunk})

                outcome = "completed"
                yield sse_event("complete", {"status": "completed"})

            except ProviderExecutionTimeout:
                outcome = "execution_timeout"
                logger.warning(
                    "Intelligence stream timed out",
                    extra={
                        "provider_id": provider.provider_id,
                        "outcome": outcome,
                    },
                )
                yield sse_event(
                    "error",
                    {
                        "code": "execution_timeout",
                        "message": "The response exceeded its time limit.",
                    },
                )

            except ProviderIdleTimeout:
                outcome = "provider_idle_timeout"
                logger.warning(
                    "Intelligence provider became idle",
                    extra={
                        "provider_id": provider.provider_id,
                        "outcome": outcome,
                    },
                )
                yield sse_event(
                    "error",
                    {
                        "code": "provider_idle_timeout",
                        "message": "The provider stopped responding.",
                    },
                )

            except ProviderExecutionError as error:
                outcome = "provider_execution_error"
                logger.warning(
                    "Intelligence provider execution failed",
                    extra={
                        "provider_id": provider.provider_id,
                        "outcome": outcome,
                        "failure_type": type(error).__name__,
                    },
                )
                yield sse_event(
                    "error",
                    {
                        "code": "provider_execution_error",
                        "message": "The provider could not complete the response.",
                    },
                )

            except (asyncio.CancelledError, GeneratorExit):
                outcome = "cancelled"
                logger.info(
                    "Intelligence stream cancelled",
                    extra={
                        "provider_id": provider.provider_id,
                        "outcome": outcome,
                    },
                )
                raise

            except Exception as error:
                outcome = "internal_error"
                logger.error(
                    "Intelligence stream failed",
                    extra={
                        "provider_id": provider.provider_id,
                        "outcome": outcome,
                        "failure_type": type(error).__name__,
                    },
                )
                yield sse_event(
                    "error",
                    {
                        "code": "internal_error",
                        "message": "An unexpected error interrupted the response.",
                    },
                )

        finally:
            try:
                await execution_stream.aclose()
            except Exception as cleanup_error:
                logger.error(
                    "Intelligence stream cleanup failed",
                    extra={
                        "provider_id": provider.provider_id,
                        "outcome": "cleanup_failed",
                        "failure_type": type(cleanup_error).__name__,
                    },
                )

            logger.info(
                "Intelligence stream finished",
                extra={
                    "provider_id": provider.provider_id,
                    "outcome": outcome,
                    "duration_ms": round(
                        (time.perf_counter() - started_at) * 1000
                    ),
                },
            )

    return StreamingResponse(
        event_stream(),
        media_type="text/event-stream",
        headers={
            "X-Lucifer-Provider": provider.provider_id,
            "Cache-Control": "no-cache, no-transform",
            "X-Accel-Buffering": "no",
        },
    )
