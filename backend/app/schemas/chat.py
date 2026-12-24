from typing import Any, Literal
from pydantic import BaseModel, Field


class ConversationTurn(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=2000)


class ToolProposal(BaseModel):
    tool_name: str
    args: dict[str, Any] = Field(default_factory=dict)
    requires_confirmation: bool = False


class NavigationProposal(BaseModel):
    route_id: str
    params: dict[str, Any] = Field(default_factory=dict)


class UnderstandRequest(BaseModel):
    owner_id: str = Field(min_length=4, max_length=128)
    message: str = Field(min_length=1, max_length=1500)
    locale_code: Literal["en", "hi", "mr"] = "en"
    local_date_iso: str | None = None
    farm_context_summary: dict[str, Any] = Field(default_factory=dict)
    history: list[ConversationTurn] = Field(default_factory=list, max_length=10)


class UnderstandResponse(BaseModel):
    intent: str
    language: Literal["en", "hi", "mr"] = "en"
    entities: dict[str, Any] = Field(default_factory=dict)
    proposed_tools: list[ToolProposal] = Field(default_factory=list)
    navigation: NavigationProposal | None = None
    follow_up_question: str | None = None
    direct_reply: str | None = None
    model: str
    latency_ms: int


class SynthesizeRequest(BaseModel):
    owner_id: str = Field(min_length=4, max_length=128)
    user_message: str = Field(min_length=1, max_length=1500)
    locale_code: Literal["en", "hi", "mr"] = "en"
    intent: str
    tool_results: list[dict[str, Any]] = Field(default_factory=list)
    history: list[ConversationTurn] = Field(default_factory=list, max_length=10)


class SynthesizeResponse(BaseModel):
    reply: str
    model: str
    latency_ms: int


class HealthResponse(BaseModel):
    status: str
    ollama_reachable: bool
    configured_model: str
    model_installed: bool
    installed_models: list[str] = Field(default_factory=list)
