from datetime import datetime, timezone
from decimal import Decimal
from secrets import token_urlsafe
from uuid import uuid4

from fastapi import HTTPException

from app.core.auth import CurrentUser
from app.repositories.contracts import MenuRepository, OrderRepository
from app.schemas.order import (
    CreateOrderRequest,
    OrderItemResponse,
    OrderResponse,
    OrderStatus,
)


def create_order(
    order_request: CreateOrderRequest,
    user_id: str,
    menu_repository: MenuRepository,
    order_repository: OrderRepository,
) -> OrderResponse:
    order_items: list[OrderItemResponse] = []
    menu_items: dict[str, dict] = {}
    total = Decimal("0")
    estimated_wait_minutes = 0

    for requested_item in order_request.items:
        menu_item = menu_repository.get_item(requested_item.menuItemId)
        if menu_item is None:
            raise HTTPException(status_code=404, detail="Menu item not found")
        if not menu_item.isAvailable:
            raise HTTPException(
                status_code=409,
                detail=f"Menu item '{requested_item.menuItemId}' is not available",
            )

        menu_items[menu_item.id] = menu_item.model_dump()
        unit_price = Decimal(str(menu_item.price))
        subtotal = unit_price * requested_item.quantity
        total += subtotal
        estimated_wait_minutes = max(
            estimated_wait_minutes,
            menu_item.preparationTime,
        )
        order_items.append(
            OrderItemResponse(
                menuItemId=menu_item.id,
                name=menu_item.name,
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
    return order_repository.create_order(order, menu_items)


def list_orders(
    user: CurrentUser,
    order_repository: OrderRepository,
) -> list[OrderResponse]:
    return order_repository.list_orders(user)


def get_order(
    order_id: str,
    user: CurrentUser,
    order_repository: OrderRepository,
) -> OrderResponse:
    order = order_repository.get_order(order_id)
    if order is None:
        raise HTTPException(status_code=404, detail="Order not found")
    if user.role == "customer" and order.userId != user.uid:
        raise HTTPException(status_code=404, detail="Order not found")
    return order


def update_order_status(
    order_id: str,
    status: OrderStatus,
    order_repository: OrderRepository,
) -> OrderResponse:
    current = order_repository.get_order(order_id)
    if current is None:
        raise HTTPException(status_code=404, detail="Order not found")

    if current.status == status:
        return current

    allowed = {
        "pending": {"accepted", "cancelled"},
        "accepted": {"preparing", "cancelled"},
        "preparing": {"ready", "cancelled"},
        "ready": {"completed", "cancelled"},
        "completed": set(),
        "cancelled": set(),
    }
    if status not in allowed.get(current.status, set()):
        raise HTTPException(
            status_code=409,
            detail=f"Invalid order status transition: {current.status} to {status}",
        )

    order = order_repository.update_status(order_id, status)
    if order is None:
        raise HTTPException(status_code=404, detail="Order not found")
    return order
