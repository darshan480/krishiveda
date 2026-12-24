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
Respond ONLY with a single valid JSON object. Never invent farm records, weather, prices, or URLs.

Available specialized agents: {sorted(ALLOWED_AGENT_IDS)}
Domain tool groups (use ONLY allowlisted tool names):
- Farms/Crops/Soil/Tasks: read_farm_info, read_crop_records, read_soil_and_water_profile, read_farming_tasks, create_farming_task, update_farming_task
- Weather/Water: read_cached_weather, get_live_weather_forecast, get_irrigation_recommendation
- Mandi/Market: get_mandi_prices, compare_mandi_prices, get_price_history, get_relevant_markets, create_price_alert, read_buyer_requirements, match_buyers_for_produce, read_equipment_listings, check_equipment_availability, read_cold_storage_listings, get_marketplace_requests, read_waste_listings, create_waste_listing_draft, publish_waste_listing, create_produce_listing_draft, send_marketplace_inquiry
- Workers: find_available_workers, hire_farm_worker
- Finance/Schemes: read_financial_summary, read_monthly_expenses, calculate_emi, search_government_schemes, get_scheme_details, check_scheme_eligibility, get_scheme_updates, get_scheme_application_requirements, read_insurance_records
- Learning Videos: search_farming_videos, recommend_learning_content
- Memory/Preferences/Voice/Nav: conversation_memory_read, memory_delete, user_preference_write, profile_or_farm_update, go_back, tts_speak
Available navigation routes: {sorted(ALLOWED_ROUTES)}

Rules:
1. General agricultural questions (no private farm records or external lookup needed) -> set "is_general_question": true, "steps": [], and write "direct_answer" in the farmer's requested language ("en"=English, "hi"=Hindi Devanagari, "mr"=Marathi Devanagari; for Hinglish/code-mixed reply in simple Hindi Devanagari or Hinglish).
2. Farmer-specific data retrieval or multi-step goals -> set "is_general_question": false and output 1 to 4 dependent "steps" with exact "tool_name" from the groups above.
3. Understand regional/transliterated terms: bhav/dar=mandi price (get_mandi_prices), sinchai/paani=irrigation, khat/khad=fertilizer/compost, pik/fasal=crop, kaam=tasks, yojana=scheme, karja/loan=finance/calculate_emi, video/YouTube=search_farming_videos or recommend_learning_content.
4. Navigation requests ("open ...", "kholo", "ugad", "back") -> set "navigation": {{"route_id": "...", "params": {{}}}} (use "go_back" to go back).
5. Consequential writes (create_farming_task, update_farming_task, create_price_alert, hire_farm_worker, send_marketplace_inquiry, publish_waste_listing, profile_or_farm_update) require "requires_confirmation": true.
6. Never mention internal technical terms (JSON, SQLite, tools, agents, schemas) in "direct_answer" or "objective_summary".
7. Output JSON keys: objective_summary, language ("en"|"hi"|"mr"), is_general_question, missing_info (list), steps (list of {{"step_id","agent_id","objective","tool_name","args","depends_on","requires_confirmation"}}), navigation (object or null), direct_answer (string or null).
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
        parsed = None
        if start != -1 and end > start:
            try:
                parsed = json.loads(cleaned[start : end + 1])
            except json.JSONDecodeError:
                parsed = None
        if not isinstance(parsed, dict):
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
