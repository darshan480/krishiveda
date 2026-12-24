import logging
from fastapi import APIRouter, Depends, HTTPException, status

from ..schemas.chat import (
    SynthesizeRequest,
    SynthesizeResponse,
    UnderstandRequest,
    UnderstandResponse,
)
from ..schemas.goal import (
    GoalPlanRequest,
    GoalPlanResponse,
    GoalReplanRequest,
)
from ..security.auth import verify_api_token
from ..services.conversation_service import ConversationService
from ..services.goal_planner_service import GoalPlannerService
from ..services.ollama_service import OllamaService, OllamaUnavailableError

logger = logging.getLogger("krishiveda.ai")
router = APIRouter(prefix="/ai", tags=["ai"])


def _get_service() -> ConversationService:
    return ConversationService(OllamaService())


def _get_goal_service() -> GoalPlannerService:
    return GoalPlannerService(OllamaService())


@router.post("/understand", response_model=UnderstandResponse)
async def understand_request(
    req: UnderstandRequest,
    _: str = Depends(verify_api_token),
    service: ConversationService = Depends(_get_service),
) -> UnderstandResponse:
    logger.info("AI understand request locale=%s history_len=%d", req.locale_code, len(req.history))
    try:
        return await service.understand(req)
    except OllamaUnavailableError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(exc),
        ) from exc


@router.post("/synthesize", response_model=SynthesizeResponse)
async def synthesize_response(
    req: SynthesizeRequest,
    _: str = Depends(verify_api_token),
    service: ConversationService = Depends(_get_service),
) -> SynthesizeResponse:
    logger.info("AI synthesize request intent=%s locale=%s", req.intent, req.locale_code)
    try:
        return await service.synthesize(req)
    except OllamaUnavailableError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(exc),
        ) from exc


@router.post("/plan_goal", response_model=GoalPlanResponse)
async def plan_goal(
    req: GoalPlanRequest,
    _: str = Depends(verify_api_token),
    service: GoalPlannerService = Depends(_get_goal_service),
) -> GoalPlanResponse:
    logger.info("AI plan_goal locale=%s history_len=%d", req.locale_code, len(req.history))
    try:
        return await service.plan_goal(req)
    except OllamaUnavailableError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(exc),
        ) from exc


@router.post("/replan_goal", response_model=GoalPlanResponse)
async def replan_goal(
    req: GoalReplanRequest,
    _: str = Depends(verify_api_token),
    service: GoalPlannerService = Depends(_get_goal_service),
) -> GoalPlanResponse:
    logger.info("AI replan_goal failed_step=%s", req.failed_step_id)
    try:
        return await service.replan_goal(req)
    except OllamaUnavailableError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(exc),
        ) from exc
