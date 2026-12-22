"""Temporary menu data access.

This in-memory repository will be replaced by the Firestore repository
coordinated by the database lead.
"""

from typing import Optional


# TEMPORARY: In-memory menu dataset for API development.
_menu_items: dict[str, dict] = {
    "burger_01": {
        "id": "burger_01",
        "name": "Chicken Burger",
        "description": "Fresh chicken burger",
        "price": 250.0,
        "imageUrl": None,
        "category": "Fast Food",
        "isAvailable": True,
        "preparationTime": 15,
    },
    "pizza_01": {
        "id": "pizza_01",
        "name": "Vegetable Pizza",
        "description": "Pizza topped with fresh vegetables",
        "price": 320.0,
        "imageUrl": None,
        "category": "Pizza",
        "isAvailable": True,
        "preparationTime": 20,
    },
}


def get_all_menu_items() -> list[dict]:
    """Return all temporary menu items."""
    return list(_menu_items.values())


def get_menu_item(item_id: str) -> Optional[dict]:
    """Return a temporary menu item by id, if it exists."""
    return _menu_items.get(item_id)


def update_menu_availability(item_id: str, is_available: bool) -> Optional[dict]:
    """Update availability and return the menu item."""
    item = _menu_items.get(item_id)
    if item is None:
        return None
    updated = dict(item)
    updated["isAvailable"] = is_available
    _menu_items[item_id] = updated
    return dict(updated)
