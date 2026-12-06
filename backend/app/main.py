from fastapi import Depends, FastAPI
from fastapi.responses import StreamingResponse

from app.core.request_limits import RequestBodyLimitMiddleware
from app.core.rate_limit import enforce_rate_limit
from app.core.security import require_api_key
from app.providers.mock import MockAIProvider
from app.schemas import IntelligenceRequest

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
