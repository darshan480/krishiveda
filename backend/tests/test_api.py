from fastapi.testclient import TestClient

from app.main import app
from app.routes.chat import _get_service
from app.services.conversation_service import ConversationService
from app.services.response_validation_service import validate_understand_json


class _StubOllama:
    model = "llama3.2:3b"

    async def chat(self, messages, json_mode=False, temperature=0.2):
        if json_mode:
            return (
                '{"intent":"crop_information","language":"en","entities":{},'
                '"proposed_tools":[{"tool_name":"read_crop_records","args":{}},'
                '{"tool_name":"drop_table_hack","args":{}}],'
                '"navigation":{"route_id":"invalid_route"}}',
                42,
            )
        return ("You are currently growing Tomato in Plot North.", 38)


def test_auth_required_on_ai_endpoints() -> None:
    client = TestClient(app)
    resp = client.post(
        "/ai/understand",
        json={"owner_id": "user-1234", "message": "What crops am I growing?"},
    )
    assert resp.status_code == 401


def test_understand_rejects_disallowed_tools_and_routes() -> None:
    app.dependency_overrides[_get_service] = lambda: ConversationService(_StubOllama())
    try:
        client = TestClient(app)
        resp = client.post(
            "/ai/understand",
            headers={"Authorization": "Bearer krishiveda-local-dev-token"},
            json={"owner_id": "user-1234", "message": "What crops am I growing?"},
        )
        assert resp.status_code == 200
        body = resp.json()
        assert body["intent"] == "crop_information"
        assert len(body["proposed_tools"]) == 1
        assert body["proposed_tools"][0]["tool_name"] == "read_crop_records"
        assert body["navigation"] is None
    finally:
        app.dependency_overrides.clear()


def test_synthesize_returns_grounded_reply() -> None:
    app.dependency_overrides[_get_service] = lambda: ConversationService(_StubOllama())
    try:
        client = TestClient(app)
        resp = client.post(
            "/ai/synthesize",
            headers={"Authorization": "Bearer krishiveda-local-dev-token"},
            json={
                "owner_id": "user-1234",
                "user_message": "What crops am I growing?",
                "locale_code": "en",
                "intent": "crop_information",
                "tool_results": [{"crop_name": "Tomato"}],
            },
        )
        assert resp.status_code == 200
        assert "Tomato" in resp.json()["reply"]
    finally:
        app.dependency_overrides.clear()


def test_validate_understand_json_handles_malformed_text() -> None:
    res = validate_understand_json("not json at all", "llama3.2:3b", 10, "hi")
    assert res.intent == "unknown"
    assert res.language == "hi"


def test_goal_plan_supports_general_qa_and_allowlists_steps() -> None:
    from app.services.goal_planner_service import validate_goal_plan_json

    raw = (
        '{"objective_summary":"Advise on irrigation","language":"en",'
        '"is_general_question":false,"missing_info":[],'
        '"steps":[{"step_id":"s1","agent_id":"weather_water","objective":"Check rain",'
        '"tool_name":"get_live_weather_forecast","args":{},"depends_on":[]},'
        '{"step_id":"s2","agent_id":"bad_agent","objective":"Bad",'
        '"tool_name":"drop_table","args":{},"depends_on":["s1"]}]}'
    )
    res = validate_goal_plan_json(raw, "llama3.2:3b", 25, "en", "Irrigate")
    assert len(res.steps) == 2
    assert res.steps[0].tool_name == "get_live_weather_forecast"
    assert res.steps[1].agent_id == "farm_operations"
    assert res.steps[1].tool_name is None
