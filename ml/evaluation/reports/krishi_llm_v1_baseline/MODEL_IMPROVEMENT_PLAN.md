# KRISHI-LLM Baseline Improvement Plan

Based strictly on the 100-case baseline run (`49/100` automated pass, `51` fail):

1. **Close Missing Tool Capabilities Before Fine-Tuning:** Implement missing AI tools identified in `MISSING_AGENT_CAPABILITIES.md` (`get_marketplace_requests`, `calculate_emi`, `user_preference_write`, `conversation_memory_read`, `profile_or_farm_update`, `publish_waste_listing`, `go_back`, `tts_speak`).
2. **Improve Tool Selection & Multilingual Grounding:** Inspect `FAILED_SCENARIOS.md` for `tool_agent_execution == 0` cases (e.g., where `llama3.2:3b` selected a wrong tool or failed to answer in Hindi/Marathi Devanagari) and refine system/RAG prompts first.
3. **Controlled QLoRA Fine-Tuning (Separate Training Set Only):** After tool gaps are closed, build a *separate* training dataset (never using `ml/evaluation/holdout/krishi_llm_v1/`) targeting multi-step JSON tool selection in `en`, `hi`, `mr`, and `code_mixed`.
