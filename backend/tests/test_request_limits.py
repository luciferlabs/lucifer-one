import pytest

from app.core.request_limits import RequestBodyLimitMiddleware


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_rejects_declared_oversized_body() -> None:
    async def app(scope, receive, send):
        raise AssertionError("Application must not receive oversized requests.")

    middleware = RequestBodyLimitMiddleware(app, max_body_bytes=10)
    sent = []

    async def receive():
        return {"type": "http.request", "body": b"", "more_body": False}

    async def send(message):
        sent.append(message)

    await middleware(
        {
            "type": "http",
            "path": "/v1/intelligence/stream",
            "headers": [(b"content-length", b"11")],
        },
        receive,
        send,
    )

    assert sent[0]["status"] == 413


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_rejects_oversized_chunked_body() -> None:
    async def app(scope, receive, send):
        raise AssertionError("Application must not receive oversized requests.")

    middleware = RequestBodyLimitMiddleware(app, max_body_bytes=10)
    sent = []
    chunks = [
        {"type": "http.request", "body": b"123456", "more_body": True},
        {"type": "http.request", "body": b"78901", "more_body": False},
    ]

    async def receive():
        return chunks.pop(0)

    async def send(message):
        sent.append(message)

    await middleware(
        {
            "type": "http",
            "path": "/v1/intelligence/stream",
            "headers": [],
        },
        receive,
        send,
    )

    assert sent[0]["status"] == 413


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_allows_body_within_limit() -> None:
    received = []

    async def app(scope, receive, send):
        message = await receive()
        received.append(message["body"])

    middleware = RequestBodyLimitMiddleware(app, max_body_bytes=10)

    async def receive():
        return {
            "type": "http.request",
            "body": b"1234567890",
            "more_body": False,
        }

    async def send(message):
        pass

    await middleware(
        {
            "type": "http",
            "path": "/v1/intelligence/stream",
            "headers": [],
        },
        receive,
        send,
    )

    assert received == [b"1234567890"]


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_does_not_limit_health_endpoint() -> None:
    called = []

    async def app(scope, receive, send):
        called.append(scope["path"])

    middleware = RequestBodyLimitMiddleware(app, max_body_bytes=10)

    async def receive():
        return {"type": "http.request", "body": b"", "more_body": False}

    async def send(message):
        pass

    await middleware(
        {
            "type": "http",
            "path": "/health",
            "headers": [(b"content-length", b"999999")],
        },
        receive,
        send,
    )

    assert called == ["/health"]


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_rejects_duplicate_content_length_headers() -> None:
    async def app(scope, receive, send):
        raise AssertionError("Application must not receive ambiguous requests.")

    middleware = RequestBodyLimitMiddleware(app, max_body_bytes=10)
    sent = []

    async def receive():
        raise AssertionError("Body must not be read.")

    async def send(message):
        sent.append(message)

    await middleware(
        {
            "type": "http",
            "path": "/v1/intelligence/stream",
            "headers": [
                (b"content-length", b"5"),
                (b"content-length", b"5"),
            ],
        },
        receive,
        send,
    )

    assert sent[0]["status"] == 400


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
@pytest.mark.parametrize("value", [b"-1", b"1.5", b" 5", b"+5", b"invalid"])
async def test_rejects_malformed_content_length(value: bytes) -> None:
    async def app(scope, receive, send):
        raise AssertionError("Application must not receive malformed requests.")

    middleware = RequestBodyLimitMiddleware(app, max_body_bytes=10)
    sent = []

    async def receive():
        raise AssertionError("Body must not be read.")

    async def send(message):
        sent.append(message)

    await middleware(
        {
            "type": "http",
            "path": "/v1/intelligence/stream",
            "headers": [(b"content-length", value)],
        },
        receive,
        send,
    )

    assert sent[0]["status"] == 400


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_rejects_content_length_with_transfer_encoding() -> None:
    async def app(scope, receive, send):
        raise AssertionError("Application must not receive ambiguous framing.")

    middleware = RequestBodyLimitMiddleware(app, max_body_bytes=10)
    sent = []

    async def receive():
        raise AssertionError("Body must not be read.")

    async def send(message):
        sent.append(message)

    await middleware(
        {
            "type": "http",
            "path": "/v1/intelligence/stream",
            "headers": [
                (b"content-length", b"5"),
                (b"transfer-encoding", b"chunked"),
            ],
        },
        receive,
        send,
    )

    assert sent[0]["status"] == 400


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_rejects_body_length_mismatch() -> None:
    async def app(scope, receive, send):
        raise AssertionError("Application must not receive mismatched body.")

    middleware = RequestBodyLimitMiddleware(app, max_body_bytes=10)
    sent = []

    async def receive():
        return {
            "type": "http.request",
            "body": b"123",
            "more_body": False,
        }

    async def send(message):
        sent.append(message)

    await middleware(
        {
            "type": "http",
            "path": "/v1/intelligence/stream",
            "headers": [(b"content-length", b"4")],
        },
        receive,
        send,
    )

    assert sent[0]["status"] == 400


@pytest.mark.anyio
@pytest.mark.parametrize("anyio_backend", ["asyncio"])
async def test_stops_cleanly_when_client_disconnects() -> None:
    async def app(scope, receive, send):
        raise AssertionError("Application must not run after client disconnect.")

    middleware = RequestBodyLimitMiddleware(app, max_body_bytes=10)

    async def receive():
        return {"type": "http.disconnect"}

    async def send(message):
        raise AssertionError("Middleware must not send a response after disconnect.")

    await middleware(
        {
            "type": "http",
            "path": "/v1/intelligence/stream",
            "headers": [],
        },
        receive,
        send,
    )
