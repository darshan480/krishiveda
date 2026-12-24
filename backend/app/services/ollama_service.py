import asyncio
import logging
import time
from typing import Any
import httpx

from ..config import settings

logger = logging.getLogger("krishiveda.ollama")


class OllamaUnavailableError(RuntimeError):
    """Raised when Ollama cannot be reached or times out."""


# Serialize CPU inference so concurrent requests do not thrash CPU threads.
_INFERENCE_SEMAPHORE = asyncio.Semaphore(1)
_METRICS: dict[str, Any] = {
    "queue_waiting": 0,
    "total_requests": 0,
    "total_timeouts": 0,
    "total_errors": 0,
    "last_latency_ms": 0,
    "warmed_up": False,
}


def get_ollama_metrics() -> dict[str, Any]:
    return dict(_METRICS)


class OllamaService:
    """Async HTTP client communicating with local Ollama runtime."""

    def __init__(
        self,
        base_url: str | None = None,
        model: str | None = None,
        timeout_seconds: float | None = None,
    ) -> None:
        self.base_url = (base_url or settings.ollama_base_url).rstrip("/")
        self.model = model or settings.ollama_model
        self.timeout_seconds = timeout_seconds or settings.ollama_timeout_seconds

    async def list_models(self) -> tuple[bool, list[str]]:
        try:
            async with httpx.AsyncClient(timeout=5.0) as client:
                resp = await client.get(f"{self.base_url}/api/tags")
                resp.raise_for_status()
                data = resp.json()
                models = [m.get("name", "") for m in data.get("models", []) if m.get("name")]
                return True, models
        except Exception:
            return False, []

    async def warmup(self) -> bool:
        """Pre-loads the model into RAM with minimal token generation."""
        payload: dict[str, Any] = {
            "model": self.model,
            "messages": [{"role": "user", "content": "ok"}],
            "stream": False,
            "keep_alive": settings.ollama_keep_alive,
            "options": {"num_ctx": 512, "num_predict": 1, "temperature": 0.0},
        }
        try:
            async with _INFERENCE_SEMAPHORE:
                async with httpx.AsyncClient(timeout=20.0) as client:
                    resp = await client.post(f"{self.base_url}/api/chat", json=payload)
                    resp.raise_for_status()
                    _METRICS["warmed_up"] = True
                    return True
        except Exception as exc:
            logger.info("Ollama warmup skipped: %s", exc)
            return False

    async def chat(
        self,
        messages: list[dict[str, str]],
        json_mode: bool = False,
        temperature: float = 0.2,
    ) -> tuple[str, int]:
        payload: dict[str, Any] = {
            "model": self.model,
            "messages": messages,
            "stream": False,
            "keep_alive": settings.ollama_keep_alive,
            "options": {
                "temperature": temperature,
                "num_ctx": settings.ollama_num_ctx,
                "num_predict": settings.ollama_num_predict,
            },
        }
        if json_mode:
            payload["format"] = "json"

        _METRICS["total_requests"] += 1
        _METRICS["queue_waiting"] += 1
        started = time.perf_counter()
        last_exc: Exception | None = None

        try:
            async with _INFERENCE_SEMAPHORE:
                _METRICS["queue_waiting"] = max(0, _METRICS["queue_waiting"] - 1)
                attempts = 1 + max(0, settings.ollama_max_retries)
                for attempt in range(attempts):
                    try:
                        async with httpx.AsyncClient(
                            timeout=self.timeout_seconds
                        ) as client:
                            resp = await client.post(
                                f"{self.base_url}/api/chat", json=payload
                            )
                            resp.raise_for_status()
                            data = resp.json()
                            elapsed_ms = int((time.perf_counter() - started) * 1000)
                            _METRICS["last_latency_ms"] = elapsed_ms
                            content = (data.get("message") or {}).get("content", "")
                            return content, elapsed_ms
                    except httpx.TimeoutException as exc:
                        last_exc = exc
                        _METRICS["total_timeouts"] += 1
                        if attempt + 1 < attempts:
                            await asyncio.sleep(0.3)
                    except httpx.HTTPError as exc:
                        last_exc = exc
                        _METRICS["total_errors"] += 1
                        if attempt + 1 < attempts:
                            await asyncio.sleep(0.3)
        except asyncio.CancelledError:
            _METRICS["queue_waiting"] = max(0, _METRICS["queue_waiting"] - 1)
            raise

        if isinstance(last_exc, httpx.TimeoutException):
            raise OllamaUnavailableError("Ollama inference timed out.") from last_exc
        raise OllamaUnavailableError(f"Ollama HTTP error: {last_exc}") from last_exc
