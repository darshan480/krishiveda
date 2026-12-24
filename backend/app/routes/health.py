from fastapi import APIRouter

from ..config import settings
from ..schemas.chat import HealthResponse
from ..services.ollama_service import OllamaService

router = APIRouter(tags=["health"])


@router.get("/health", response_model=HealthResponse)
async def health_check() -> HealthResponse:
    ollama = OllamaService()
    reachable, installed = await ollama.list_models()
    model_ok = any(
        m == settings.ollama_model or m.startswith(f"{settings.ollama_model}:")
        for m in installed
    )
    return HealthResponse(
        status="ok" if reachable and model_ok else "degraded",
        ollama_reachable=reachable,
        configured_model=settings.ollama_model,
        model_installed=model_ok,
        installed_models=installed,
    )
