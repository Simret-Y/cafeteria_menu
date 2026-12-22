"""Temporary in-memory order storage."""

from copy import deepcopy
from datetime import datetime, timezone
from typing import Optional

from app.schemas.order import OrderResponse


# TEMPORARY: Replace with the coordinated Firestore repository later.
_orders: dict[str, OrderResponse] = {}


def save_order(order: OrderResponse) -> OrderResponse:
    """Store an order and return an independent copy."""
    _orders[order.id] = deepcopy(order)
    return deepcopy(order)


def get_all_orders() -> list[OrderResponse]:
    """Return independent copies of all temporarily stored orders."""
    return [deepcopy(order) for order in _orders.values()]


def get_order(order_id: str) -> Optional[OrderResponse]:
    """Return a stored order, if it exists."""
    order = _orders.get(order_id)
    return deepcopy(order) if order is not None else None


def update_order_status(order_id: str, status: str) -> Optional[OrderResponse]:
    """Update and return an order status."""
    order = _orders.get(order_id)
    if order is None:
        return None

    updated = order.model_copy(
        update={
            "status": status,
            "updatedAt": datetime.now(timezone.utc),
        },
    )
    _orders[order_id] = updated
    return deepcopy(updated)
