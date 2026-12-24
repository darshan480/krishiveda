"""Baseline evaluator for KRISHI-LLM (/ai/plan_goal) without fine-tuning."""

from __future__ import annotations

import json
from pathlib import Path

import httpx

DATASET_PATH = Path(__file__).resolve().parent / "llama_baseline_eval_dataset.json"
BACKEND_URL = "http://127.0.0.1:8000/ai/plan_goal"
TOKEN = "krishiveda-local-dev-token"


def main() -> None:
    cases = json.loads(DATASET_PATH.read_text(encoding="utf-8"))
    headers = {"Authorization": f"Bearer {TOKEN}"}
    results = []
    with httpx.Client(timeout=120.0) as client:
        for case in cases:
            resp = client.post(
                BACKEND_URL,
                headers=headers,
                json={
                    "owner_id": "eval-farmer-1",
                    "goal_text": case["goal_text"],
                    "locale_code": case["locale"],
                },
            )
            data = resp.json()
            planned_tools = [
                s.get("tool_name") for s in data.get("steps", []) if s.get("tool_name")
            ]
            results.append(
                {
                    "id": case["id"],
                    "status": resp.status_code,
                    "is_general_question": data.get("is_general_question"),
                    "planned_tools": planned_tools,
                    "latency_ms": data.get("latency_ms"),
                }
            )
    print(json.dumps(results, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
