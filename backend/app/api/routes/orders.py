from fastapi import APIRouter, Depends, status

from app.core.auth import get_current_user_id
from app.schemas.order import (
    CreateOrderRequest,
    OrderListResponse,
    OrderResponse,
    OrderStatusUpdate,
)
from app.services.order_service import (
    create_order,
    get_order,
    list_orders,
    update_order_status,
)

router = APIRouter(prefix="/orders", tags=["orders"])


@router.post(
    "",
    response_model=OrderResponse,
    status_code=status.HTTP_201_CREATED,
)
def submit_order(
    order_request: CreateOrderRequest,
    user_id: str = Depends(get_current_user_id),
) -> OrderResponse:
    return create_order(order_request, user_id)


@router.get("", response_model=OrderListResponse)
def retrieve_orders() -> OrderListResponse:
    return OrderListResponse(items=list_orders())


@router.get("/{order_id}", response_model=OrderResponse)
def retrieve_order(order_id: str) -> OrderResponse:
    return get_order(order_id)


@router.patch("/{order_id}/status", response_model=OrderResponse)
def change_order_status(
    order_id: str,
    update: OrderStatusUpdate,
) -> OrderResponse:
    return update_order_status(order_id, update.status)
