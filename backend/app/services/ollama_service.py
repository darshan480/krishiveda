import time
from typing import Any
import httpx

from ..config import settings


class OllamaUnavailableError(RuntimeError):
    """Raised when Ollama cannot be reached or times out."""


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
            "options": {"temperature": temperature},
        }
        if json_mode:
            payload["format"] = "json"

        started = time.perf_counter()
        try:
            async with httpx.AsyncClient(timeout=self.timeout_seconds) as client:
                resp = await client.post(f"{self.base_url}/api/chat", json=payload)
                resp.raise_for_status()
                data = resp.json()
        except httpx.TimeoutException as exc:
            raise OllamaUnavailableError("Ollama inference timed out.") from exc
        except httpx.HTTPError as exc:
            raise OllamaUnavailableError(f"Ollama HTTP error: {exc}") from exc

        elapsed_ms = int((time.perf_counter() - started) * 1000)
        content = (data.get("message") or {}).get("content", "")
        return content, elapsed_ms
