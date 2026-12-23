from fastapi import APIRouter, Depends, HTTPException, status

from app.core.auth import CurrentUser, require_roles
from app.core.dependencies import get_menu_repository
from app.repositories.contracts import MenuRepository
from app.schemas.menu import (
    MenuAvailabilityUpdateRequest,
    MenuItemResponse,
    MenuListResponse,
)

router = APIRouter(prefix="/menu", tags=["menu"])


@router.get("", response_model=MenuListResponse)
def list_menu_items(
    repository: MenuRepository = Depends(get_menu_repository),
) -> MenuListResponse:
    return MenuListResponse(items=repository.list_items())


@router.get("/{item_id}", response_model=MenuItemResponse)
def retrieve_menu_item(
    item_id: str,
    repository: MenuRepository = Depends(get_menu_repository),
) -> MenuItemResponse:
    item = repository.get_item(item_id)
    if item is None:
        raise HTTPException(status_code=404, detail="Menu item not found")
    return item


@router.patch(
    "/{item_id}/availability",
    response_model=MenuItemResponse,
    dependencies=[Depends(require_roles("manager"))],
)
def set_menu_item_availability(
    item_id: str,
    request: MenuAvailabilityUpdateRequest,
    repository: MenuRepository = Depends(get_menu_repository),
) -> MenuItemResponse:
    item = repository.update_availability(item_id, request.isAvailable)
    if item is None:
        raise HTTPException(status_code=404, detail="Menu item not found")
    return item
