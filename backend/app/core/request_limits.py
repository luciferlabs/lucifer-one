from collections.abc import Awaitable, Callable
from typing import Any


MAX_REQUEST_BODY_BYTES = 512 * 1024
PROTECTED_PATH = "/v1/intelligence/stream"


class RequestBodyLimitMiddleware:
    def __init__(
        self,
        app: Callable[..., Awaitable[None]],
        max_body_bytes: int = MAX_REQUEST_BODY_BYTES,
    ) -> None:
        self.app = app
        self.max_body_bytes = max_body_bytes

    async def __call__(
        self,
        scope: dict[str, Any],
        receive: Callable[..., Awaitable[dict[str, Any]]],
        send: Callable[..., Awaitable[None]],
    ) -> None:
        if scope["type"] != "http" or scope["path"] != PROTECTED_PATH:
            await self.app(scope, receive, send)
            return

        raw_headers = scope.get("headers", [])

        content_lengths = [
            value
            for name, value in raw_headers
            if name.lower() == b"content-length"
        ]
        transfer_encoding = any(
            name.lower() == b"transfer-encoding"
            for name, _ in raw_headers
        )

        if len(content_lengths) > 1 or (content_lengths and transfer_encoding):
            await self._reject(send, 400, "Ambiguous request body framing.")
            return

        declared_length = None

        if content_lengths:
            raw_length = content_lengths[0]

            if not raw_length.isdigit():
                await self._reject(send, 400, "Invalid Content-Length header.")
                return

            declared_length = int(raw_length)

            if declared_length > self.max_body_bytes:
                await self._reject(send, 413, "Request body exceeds the 512 KB limit.")
                return

        body_chunks: list[bytes] = []
        total_bytes = 0

        while True:
            message = await receive()

            if message["type"] == "http.disconnect":
                return

            if message["type"] != "http.request":
                continue

            chunk = message.get("body", b"")
            total_bytes += len(chunk)

            if total_bytes > self.max_body_bytes:
                await self._reject(send, 413, "Request body exceeds the 512 KB limit.")
                return

            body_chunks.append(chunk)

            if not message.get("more_body", False):
                break

        if declared_length is not None and total_bytes != declared_length:
            await self._reject(send, 400, "Request body length does not match Content-Length.")
            return

        body = b"".join(body_chunks)
        body_sent = False

        async def replay_receive() -> dict[str, Any]:
            nonlocal body_sent

            if not body_sent:
                body_sent = True
                return {
                    "type": "http.request",
                    "body": body,
                    "more_body": False,
                }

            return await receive()

        await self.app(scope, replay_receive, send)

    @staticmethod
    async def _reject(
        send: Callable[..., Awaitable[None]],
        status_code: int,
        detail: str,
    ) -> None:
        body = ('{"detail":"' + detail + '"}').encode("utf-8")

        await send(
            {
                "type": "http.response.start",
                "status": status_code,
                "headers": [
                    (b"content-type", b"application/json"),
                    (b"content-length", str(len(body)).encode("ascii")),
                ],
            }
        )
        await send(
            {
                "type": "http.response.body",
                "body": body,
                "more_body": False,
            }
        )
