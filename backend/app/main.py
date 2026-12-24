from contextlib import asynccontextmanager
import logging
from fastapi import FastAPI

from .routes.chat import router as chat_router
from .routes.health import router as health_router
from .routes.integrations import router as integrations_router
from .services.ollama_service import OllamaService

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(name)s: %(message)s",
)


@asynccontextmanager
async def lifespan(_app: FastAPI):
    await OllamaService().warmup()
    yield


app = FastAPI(
    title="KRISHIVEDA Local AI Bridge",
    version="1.1.0",
    description="Authenticated FastAPI bridge for Ollama Llama 3.2 3B agricultural NLU, goal planning, and grounded synthesis.",
    lifespan=lifespan,
)

app.include_router(health_router)
app.include_router(chat_router)
app.include_router(integrations_router)
