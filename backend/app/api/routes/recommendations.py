from fastapi import APIRouter, Depends

from app.core.auth import get_current_user
from app.core.dependencies import get_menu_repository
from app.repositories.contracts import MenuRepository
from app.schemas.recommendation import (
    RecommendationRequest,
    RecommendationResponse,
)
from app.services.recommendation_service import get_recommendations

router = APIRouter(prefix="/recommendations", tags=["recommendations"])


@router.post(
    "",
    response_model=RecommendationResponse,
    dependencies=[Depends(get_current_user)],
)
def recommend_menu_items(
    request: RecommendationRequest,
    menu_repository: MenuRepository = Depends(get_menu_repository),
) -> RecommendationResponse:
    return get_recommendations(request, menu_repository)
