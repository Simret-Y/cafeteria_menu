from fastapi import APIRouter, HTTPException

from app.repositories.menu_repository import (
    get_all_menu_items,
    get_menu_item,
    update_menu_availability,
)
from app.schemas.menu import MenuItemResponse, MenuListResponse
from app.schemas.menu_update import MenuAvailabilityUpdate

router = APIRouter(prefix="/menu", tags=["menu"])


@router.get("", response_model=MenuListResponse)
def list_menu_items() -> MenuListResponse:
    return MenuListResponse(items=get_all_menu_items())


@router.get("/{item_id}", response_model=MenuItemResponse)
def retrieve_menu_item(item_id: str) -> MenuItemResponse:
    item = get_menu_item(item_id)
    if item is None:
        raise HTTPException(status_code=404, detail="Menu item not found")
    return MenuItemResponse(**item)


@router.patch("/{item_id}/availability", response_model=MenuItemResponse)
def set_menu_availability(
    item_id: str,
    update: MenuAvailabilityUpdate,
) -> MenuItemResponse:
    item = update_menu_availability(item_id, update.isAvailable)
    if item is None:
        raise HTTPException(status_code=404, detail="Menu item not found")
    return MenuItemResponse(**item)
