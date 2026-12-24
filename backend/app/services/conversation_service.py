import json

from ..schemas.chat import (
    SynthesizeRequest,
    SynthesizeResponse,
    UnderstandRequest,
    UnderstandResponse,
)
from .ollama_service import OllamaService
from .response_validation_service import (
    ALLOWED_INTENTS,
    ALLOWED_ROUTES,
    ALLOWED_TOOLS,
    validate_understand_json,
)

_UNDERSTAND_SYSTEM_PROMPT = f"""You are the NLU planner for KRISHIVEDA, an agricultural AI assistant.
Respond ONLY with a single valid JSON object. Never invent farm records, weather, or prices.
Allowed intents: {sorted(ALLOWED_INTENTS)}
Allowed tools: {sorted(ALLOWED_TOOLS)}
Allowed navigation route_id values: {sorted(ALLOWED_ROUTES)}

Rules:
1. If user asks what crops they are growing or about their planted crop -> intent "crop_information", proposed_tools: [{{"tool_name": "read_crop_records", "args": {{}}}}].
2. If user asks about weather or rain tomorrow -> intent "weather_risk", proposed_tools: [{{"tool_name": "get_live_weather_forecast", "args": {{}}}}].
3. If user asks whether irrigation is needed or about soil/water -> intent "irrigation_planning", proposed_tools: [{{"tool_name": "get_irrigation_recommendation", "args": {{}}}}].
4. If user asks about monthly expenses or spending -> intent "financial_summary", proposed_tools: [{{"tool_name": "read_monthly_expenses", "args": {{}}}}].
5. If user asks to create a reminder or farming task -> intent "daily_farming_tasks", proposed_tools: [{{"tool_name": "create_farming_task", "args": {{"title": "...", "due_date_iso": "..."}}}}]. Resolve relative dates like "tomorrow" using local_date_iso.
6. If user asks to rent a tractor, harvester, sprayer, or farm equipment (in English, Hindi, Marathi, or Hinglish like "tractor rent karna hai") -> intent "equipment_assistance", proposed_tools: [{{"tool_name": "read_equipment_listings", "args": {{}}}}].
7. If user asks about government schemes, subsidies, PM-KISAN, PMFBY, or KCC -> intent "government_scheme_assistance", proposed_tools: [{{"tool_name": "search_government_schemes", "args": {{}}}}].
8. If user asks about crop disease, leaf spots, or wants to scan a diseased leaf -> intent "crop_disease_assistance", navigation: {{"route_id": "crop_disease", "params": {{}}}}.
9. If user asks to open/take them to a screen (e.g. "Take me to my crops") -> intent "navigation", navigation: {{"route_id": "my_crop", "params": {{}}}}.
10. Output JSON keys: intent, language ("en"|"hi"|"mr"), entities (object), proposed_tools (list), navigation (object or null), follow_up_question (string or null), direct_reply (string or null).
"""

_SYNTHESIZE_SYSTEM_PROMPT = """You are KRISHI AI, a helpful agricultural voice assistant for Indian farmers.
Rules:
1. Ground your answer STRICTLY in the provided tool_results JSON. Never invent numbers, dates, crops, expenses, schemes, or weather readings.
2. Structure every helpful answer naturally in plain farmer-friendly language: give the direct answer + evidence from their records, clearly mention any missing information or uncertainty, and suggest one practical next step.
3. NEVER mention internal technical terms (such as JSON, SQLite, Master Orchestrator, AgentDomain, ToolRegistry, or schema names) to the farmer.
4. Keep spoken responses concise (2 to 4 clear sentences), warm, and practical.
5. Reply in the requested language: "en" (English), "hi" (Hindi Devanagari), or "mr" (Marathi Devanagari).
"""


class ConversationService:
    """Orchestrates NLU planning and grounded response synthesis via Ollama."""

    def __init__(self, ollama: OllamaService) -> None:
        self.ollama = ollama

    async def understand(self, req: UnderstandRequest) -> UnderstandResponse:
        messages: list[dict[str, str]] = [
            {"role": "system", "content": _UNDERSTAND_SYSTEM_PROMPT}
        ]
        for turn in req.history[-6:]:
            messages.append({"role": turn.role, "content": turn.content})

        user_payload = {
            "user_message": req.message,
            "preferred_locale": req.locale_code,
            "local_date_iso": req.local_date_iso,
            "farm_context_summary": req.farm_context_summary,
        }
        messages.append({"role": "user", "content": json.dumps(user_payload, ensure_ascii=False)})

        raw, latency_ms = await self.ollama.chat(
            messages=messages,
            json_mode=True,
            temperature=0.1,
        )
        return validate_understand_json(
            raw_text=raw,
            model_name=self.ollama.model,
            latency_ms=latency_ms,
            fallback_lang=req.locale_code,
        )

    async def synthesize(self, req: SynthesizeRequest) -> SynthesizeResponse:
        messages: list[dict[str, str]] = [
            {"role": "system", "content": _SYNTHESIZE_SYSTEM_PROMPT}
        ]
        for turn in req.history[-4:]:
            messages.append({"role": turn.role, "content": turn.content})

        payload = {
            "user_message": req.user_message,
            "reply_language": req.locale_code,
            "intent": req.intent,
            "tool_results": req.tool_results,
        }
        messages.append({"role": "user", "content": json.dumps(payload, ensure_ascii=False)})

        reply, latency_ms = await self.ollama.chat(
            messages=messages,
            json_mode=False,
            temperature=0.25,
        )
        return SynthesizeResponse(
            reply=reply.strip(),
            model=self.ollama.model,
            latency_ms=latency_ms,
        )
