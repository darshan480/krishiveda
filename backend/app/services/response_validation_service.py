import json
from typing import Any

from ..schemas.chat import NavigationProposal, ToolProposal, UnderstandResponse

ALLOWED_INTENTS: set[str] = {
    "crop_information",
    "crop_recommendation",
    "crop_disease_assistance",
    "crop_rotation",
    "irrigation_planning",
    "weather_risk",
    "harvest_planning",
    "mandi_price_information",
    "buyer_matching",
    "loan_affordability",
    "financial_summary",
    "government_scheme_assistance",
    "waste_utilization",
    "equipment_assistance",
    "daily_farming_tasks",
    "navigation",
    "general_greeting",
    "unknown",
}

ALLOWED_TOOLS: set[str] = {
    "read_farm_info",
    "read_crop_records",
    "read_farming_tasks",
    "create_farming_task",
    "update_farming_task",
    "read_cached_weather",
    "get_live_weather_forecast",
    "read_soil_and_water_profile",
    "get_irrigation_recommendation",
    "read_financial_summary",
    "read_monthly_expenses",
    "calculate_emi",
    "search_government_schemes",
    "get_scheme_details",
    "check_scheme_eligibility",
    "get_scheme_updates",
    "get_scheme_application_requirements",
    "read_insurance_records",
    "read_waste_listings",
    "publish_waste_listing",
    "read_buyer_requirements",
    "read_equipment_listings",
    "check_equipment_availability",
    "read_cold_storage_listings",
    "get_marketplace_requests",
    "create_waste_listing_draft",
    "create_produce_listing_draft",
    "match_buyers_for_produce",
    "find_available_workers",
    "hire_farm_worker",
    "send_marketplace_inquiry",
    "get_mandi_prices",
    "compare_mandi_prices",
    "get_price_history",
    "get_relevant_markets",
    "create_price_alert",
    "search_farming_videos",
    "recommend_learning_content",
    "conversation_memory_read",
    "memory_delete",
    "user_preference_write",
    "profile_or_farm_update",
    "go_back",
    "tts_speak",
}

CONSEQUENTIAL_TOOLS: set[str] = {
    "create_farming_task",
    "update_farming_task",
    "create_waste_listing_draft",
    "publish_waste_listing",
    "create_produce_listing_draft",
    "create_price_alert",
    "hire_farm_worker",
    "send_marketplace_inquiry",
    "profile_or_farm_update",
}

ALLOWED_ROUTES: set[str] = {
    "my_crop",
    "crop_disease",
    "agri_equipment",
    "waste_to_value",
    "smart_irrigation",
    "government_schemes",
    "my_farm",
    "marketplace",
    "finance_loans",
    "knowledge_hub",
    "mandi_prices",
    "notifications",
    "go_back",
}


def validate_understand_json(
    raw_text: str,
    model_name: str,
    latency_ms: int,
    fallback_lang: str,
) -> UnderstandResponse:
    """Parses and strictly allowlist-validates Llama's structured JSON output."""
    try:
        parsed: dict[str, Any] = json.loads(raw_text)
    except json.JSONDecodeError:
        cleaned = raw_text.strip()
        start = cleaned.find("{")
        end = cleaned.rfind("}")
        if start != -1 and end > start:
            parsed = json.loads(cleaned[start : end + 1])
        else:
            return UnderstandResponse(
                intent="unknown",
                language=fallback_lang if fallback_lang in {"en", "hi", "mr"} else "en",
                model=model_name,
                latency_ms=latency_ms,
            )

    intent = str(parsed.get("intent", "unknown")).strip()
    if intent not in ALLOWED_INTENTS:
        intent = "unknown"

    lang = str(parsed.get("language", fallback_lang)).strip()
    if lang not in {"en", "hi", "mr"}:
        lang = fallback_lang if fallback_lang in {"en", "hi", "mr"} else "en"

    tools: list[ToolProposal] = []
    for raw_tool in parsed.get("proposed_tools", []) or []:
        if not isinstance(raw_tool, dict):
            continue
        t_name = str(raw_tool.get("tool_name", "")).strip()
        if t_name in ALLOWED_TOOLS:
            args = raw_tool.get("args")
            tools.append(
                ToolProposal(
                    tool_name=t_name,
                    args=args if isinstance(args, dict) else {},
                    requires_confirmation=t_name in CONSEQUENTIAL_TOOLS,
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

    entities = parsed.get("entities")
    return UnderstandResponse(
        intent=intent,
        language=lang,  # type: ignore[arg-type]
        entities=entities if isinstance(entities, dict) else {},
        proposed_tools=tools,
        navigation=nav_obj,
        follow_up_question=parsed.get("follow_up_question"),
        direct_reply=parsed.get("direct_reply"),
        model=model_name,
        latency_ms=latency_ms,
    )
