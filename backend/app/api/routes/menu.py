from fastapi import APIRouter, HTTPException

from app.repositories.menu_repository import (
    get_all_menu_items,
    get_menu_item,
)
from app.schemas.menu import MenuItemResponse, MenuListResponse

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
