from typing import Any, Literal
from pydantic import BaseModel, Field

from .chat import ConversationTurn, NavigationProposal


class GoalStepProposal(BaseModel):
    step_id: str
    agent_id: Literal[
        "crop_intelligence",
        "weather_water",
        "market_trade",
        "finance_risk",
        "resource_sustainability",
        "farm_operations",
    ]
    objective: str
    tool_name: str | None = None
    args: dict[str, Any] = Field(default_factory=dict)
    depends_on: list[str] = Field(default_factory=list)
    requires_confirmation: bool = False


class GoalPlanRequest(BaseModel):
    owner_id: str = Field(min_length=4, max_length=128)
    goal_text: str = Field(min_length=1, max_length=1500)
    locale_code: Literal["en", "hi", "mr"] = "en"
    local_date_iso: str | None = None
    farm_context_summary: dict[str, Any] = Field(default_factory=dict)
    farmer_memory: list[str] = Field(default_factory=list, max_length=10)
    history: list[ConversationTurn] = Field(default_factory=list, max_length=10)


class GoalPlanResponse(BaseModel):
    objective_summary: str
    language: Literal["en", "hi", "mr"] = "en"
    is_general_question: bool = False
    missing_info: list[str] = Field(default_factory=list)
    steps: list[GoalStepProposal] = Field(default_factory=list)
    navigation: NavigationProposal | None = None
    direct_answer: str | None = None
    model: str
    latency_ms: int


class GoalReplanRequest(BaseModel):
    owner_id: str = Field(min_length=4, max_length=128)
    goal_text: str = Field(min_length=1, max_length=1500)
    failed_step_id: str
    failed_tool: str | None = None
    error_message: str
    completed_results: list[dict[str, Any]] = Field(default_factory=list)
    locale_code: Literal["en", "hi", "mr"] = "en"
