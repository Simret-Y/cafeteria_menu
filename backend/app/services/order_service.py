from datetime import datetime, timezone
from decimal import Decimal
from secrets import token_urlsafe
from uuid import uuid4

from fastapi import HTTPException

from app.repositories.menu_repository import get_menu_item
from app.repositories.order_repository import (
    get_all_orders as get_stored_orders,
    get_order as get_stored_order,
    save_order,
    update_order_status as update_stored_order_status,
)
from app.schemas.order import (
    CreateOrderRequest,
    OrderItemResponse,
    OrderResponse,
)


def create_order(
    order_request: CreateOrderRequest,
    user_id: str,
) -> OrderResponse:
    order_items: list[OrderItemResponse] = []
    total = Decimal("0")
    estimated_wait_minutes = 0

    for requested_item in order_request.items:
        menu_item = get_menu_item(requested_item.menuItemId)
        if menu_item is None:
            raise HTTPException(status_code=404, detail="Menu item not found")
        if not menu_item["isAvailable"]:
            raise HTTPException(
                status_code=409,
                detail=f"Menu item '{requested_item.menuItemId}' is not available",
            )

        unit_price = Decimal(str(menu_item["price"]))
        subtotal = unit_price * requested_item.quantity
        total += subtotal
        estimated_wait_minutes = max(
            estimated_wait_minutes,
            menu_item["preparationTime"],
        )
        order_items.append(
            OrderItemResponse(
                menuItemId=menu_item["id"],
                name=menu_item["name"],
                quantity=requested_item.quantity,
                unitPrice=float(unit_price),
                subtotal=float(subtotal),
            )
        )

    now = datetime.now(timezone.utc)
    order = OrderResponse(
        id=f"order_{uuid4().hex}",
        userId=user_id,
        customerName=order_request.customerName,
        phoneNumber=order_request.phoneNumber,
        pickupNote=order_request.pickupNote,
        paymentMethod=order_request.paymentMethod,
        items=order_items,
        totalAmount=float(total),
        status="pending",
        estimatedWaitMinutes=estimated_wait_minutes,
        pickupToken=token_urlsafe(6),
        createdAt=now,
        updatedAt=now,
    )
    return save_order(order)


def list_orders() -> list[OrderResponse]:
    return get_stored_orders()


def get_order(order_id: str) -> OrderResponse:
    order = get_stored_order(order_id)
    if order is None:
        raise HTTPException(status_code=404, detail="Order not found")
    return order


def update_order_status(order_id: str, status: str) -> OrderResponse:
    order = update_stored_order_status(order_id, status)
    if order is None:
        raise HTTPException(status_code=404, detail="Order not found")
    return order
