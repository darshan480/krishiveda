import json
from typing import Any

from ..schemas.chat import NavigationProposal
from ..schemas.goal import (
    GoalPlanRequest,
    GoalPlanResponse,
    GoalReplanRequest,
    GoalStepProposal,
)
from .ollama_service import OllamaService
from .rag_service import AgriRagService
from .response_validation_service import (
    ALLOWED_ROUTES,
    ALLOWED_TOOLS,
    CONSEQUENTIAL_TOOLS,
)

ALLOWED_AGENT_IDS: set[str] = {
    "crop_intelligence",
    "weather_water",
    "market_trade",
    "finance_risk",
    "resource_sustainability",
    "farm_operations",
}

_GOAL_PLAN_PROMPT = f"""You are KRISHI-LLM, the goal-driven agricultural intelligence planner for KRISHIVEDA.
Respond ONLY with a single valid JSON object. Never invent farm records, weather, or prices.

Available specialized agents: {sorted(ALLOWED_AGENT_IDS)}
Available allowlisted tools: {sorted(ALLOWED_TOOLS)}
Available navigation routes: {sorted(ALLOWED_ROUTES)}

Rules:
1. For general agricultural knowledge questions that do NOT need the farmer's private records (e.g. "How do I make vermicompost?", "Why do tomato leaves curl?"), set "is_general_question": true, "steps": [], and provide a concise, helpful, honest "direct_answer" in the farmer's language ("en", "hi", or "mr"). Never diagnose a plant disease definitively without lab/visual verification.
2. For farmer-specific goals (e.g. checking crops, weather + irrigation, monthly expenses, equipment rental, schemes, tasks), set "is_general_question": false and decompose into 1 to 4 dependent "steps" assigned to the appropriate specialized agent(s).
3. Each step object must have: "step_id" ("s1", "s2", ...), "agent_id", "objective", "tool_name" (must be in allowlisted tools or null), "args" (object), "depends_on" (list of prior step_ids).
4. If the farmer asks to open a screen, set "navigation": {{"route_id": "...", "params": {{}}}}.
5. Never mention internal technical terms (JSON, SQLite, tools, agents, schemas) in "direct_answer" or "objective_summary".
6. Output JSON keys: objective_summary, language ("en"|"hi"|"mr"), is_general_question, missing_info (list), steps (list), navigation (object or null), direct_answer (string or null).
"""

_REPLAN_PROMPT = f"""You are KRISHI-LLM replanning a failed agricultural step.
Respond ONLY with a single valid JSON object with keys: objective_summary, language, is_general_question, missing_info, steps, navigation, direct_answer.
Allowed agents: {sorted(ALLOWED_AGENT_IDS)}
Allowed tools: {sorted(ALLOWED_TOOLS)}
If no alternative tool can safely recover, set steps: [] and provide a helpful, honest "direct_answer" explaining what could not be completed and the next practical step.
"""


def validate_goal_plan_json(
    raw_text: str,
    model_name: str,
    latency_ms: int,
    fallback_lang: str,
    fallback_goal: str,
) -> GoalPlanResponse:
    try:
        parsed: dict[str, Any] = json.loads(raw_text)
    except json.JSONDecodeError:
        cleaned = raw_text.strip()
        start = cleaned.find("{")
        end = cleaned.rfind("}")
        if start != -1 and end > start:
            parsed = json.loads(cleaned[start : end + 1])
        else:
            return GoalPlanResponse(
                objective_summary=fallback_goal,
                language=fallback_lang if fallback_lang in {"en", "hi", "mr"} else "en",
                model=model_name,
                latency_ms=latency_ms,
            )

    lang = str(parsed.get("language", fallback_lang)).strip()
    if lang not in {"en", "hi", "mr"}:
        lang = fallback_lang if fallback_lang in {"en", "hi", "mr"} else "en"

    steps: list[GoalStepProposal] = []
    for idx, raw_step in enumerate(parsed.get("steps", []) or []):
        if not isinstance(raw_step, dict):
            continue
        agent_id = str(raw_step.get("agent_id", "farm_operations")).strip()
        if agent_id not in ALLOWED_AGENT_IDS:
            agent_id = "farm_operations"
        tool_name = raw_step.get("tool_name")
        if tool_name is not None:
            tool_name = str(tool_name).strip()
            if tool_name not in ALLOWED_TOOLS:
                tool_name = None
        step_id = str(raw_step.get("step_id") or f"s{idx + 1}")
        depends = raw_step.get("depends_on")
        args = raw_step.get("args")
        steps.append(
            GoalStepProposal(
                step_id=step_id,
                agent_id=agent_id,  # type: ignore[arg-type]
                objective=str(raw_step.get("objective") or fallback_goal),
                tool_name=tool_name,
                args=args if isinstance(args, dict) else {},
                depends_on=[str(d) for d in depends] if isinstance(depends, list) else [],
                requires_confirmation=bool(tool_name in CONSEQUENTIAL_TOOLS),
            )
        )

    nav_obj: NavigationProposal | None = None
    raw_nav = parsed.get("navigation")
    if isinstance(raw_nav, dict):
        route_id = str(raw_nav.get("route_id", "")).strip()
        if route_id in ALLOWED_ROUTES:
            params = raw_nav.get("params")
            nav_obj = NavigationProposal(
                route_id=route_id,
                params=params if isinstance(params, dict) else {},
            )

    missing = parsed.get("missing_info")
    return GoalPlanResponse(
        objective_summary=str(parsed.get("objective_summary") or fallback_goal),
        language=lang,  # type: ignore[arg-type]
        is_general_question=bool(parsed.get("is_general_question", False)),
        missing_info=[str(m) for m in missing] if isinstance(missing, list) else [],
        steps=steps[:4],
        navigation=nav_obj,
        direct_answer=parsed.get("direct_answer"),
        model=model_name,
        latency_ms=latency_ms,
    )


class GoalPlannerService:
    def __init__(
        self,
        ollama: OllamaService,
        rag: AgriRagService | None = None,
    ) -> None:
        self.ollama = ollama
        self.rag = rag or AgriRagService()

    async def plan_goal(self, req: GoalPlanRequest) -> GoalPlanResponse:
        messages: list[dict[str, str]] = [
            {"role": "system", "content": _GOAL_PLAN_PROMPT}
        ]
        for turn in req.history[-6:]:
            messages.append({"role": turn.role, "content": turn.content})
        rag_refs = self.rag.retrieve(req.goal_text, top_k=2)
        payload = {
            "goal": req.goal_text,
            "preferred_locale": req.locale_code,
            "local_date_iso": req.local_date_iso,
            "farm_context_summary": req.farm_context_summary,
            "farmer_memory": req.farmer_memory,
            "verified_agri_knowledge": rag_refs,
        }
        messages.append({"role": "user", "content": json.dumps(payload, ensure_ascii=False)})
        raw, latency_ms = await self.ollama.chat(
            messages=messages, json_mode=True, temperature=0.15
        )
        return validate_goal_plan_json(
            raw_text=raw,
            model_name=self.ollama.model,
            latency_ms=latency_ms,
            fallback_lang=req.locale_code,
            fallback_goal=req.goal_text,
        )

    async def replan_goal(self, req: GoalReplanRequest) -> GoalPlanResponse:
        messages: list[dict[str, str]] = [
            {"role": "system", "content": _REPLAN_PROMPT},
            {
                "role": "user",
                "content": json.dumps(req.model_dump(), ensure_ascii=False),
            },
        ]
        raw, latency_ms = await self.ollama.chat(
            messages=messages, json_mode=True, temperature=0.15
        )
        return validate_goal_plan_json(
            raw_text=raw,
            model_name=self.ollama.model,
            latency_ms=latency_ms,
            fallback_lang=req.locale_code,
            fallback_goal=req.goal_text,
        )
