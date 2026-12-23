from fastapi import APIRouter, Depends, status

from app.core.auth import CurrentUser, get_current_user, require_roles
from app.core.dependencies import get_menu_repository, get_order_repository
from app.repositories.contracts import MenuRepository, OrderRepository
from app.schemas.order import (
    CreateOrderRequest,
    OrderListResponse,
    OrderResponse,
    OrderStatusUpdateRequest,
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
    user: CurrentUser = Depends(require_roles("customer")),
    menu_repository: MenuRepository = Depends(get_menu_repository),
    order_repository: OrderRepository = Depends(get_order_repository),
) -> OrderResponse:
    return create_order(
        order_request,
        user.uid,
        menu_repository,
        order_repository,
    )


@router.get("", response_model=OrderListResponse)
def retrieve_orders(
    user: CurrentUser = Depends(get_current_user),
    order_repository: OrderRepository = Depends(get_order_repository),
) -> OrderListResponse:
    return OrderListResponse(items=list_orders(user, order_repository))


@router.get("/{order_id}", response_model=OrderResponse)
def retrieve_order(
    order_id: str,
    user: CurrentUser = Depends(get_current_user),
    order_repository: OrderRepository = Depends(get_order_repository),
) -> OrderResponse:
    return get_order(order_id, user, order_repository)


@router.patch(
    "/{order_id}/status",
    response_model=OrderResponse,
    dependencies=[Depends(require_roles("staff", "manager"))],
)
def set_order_status(
    order_id: str,
    request: OrderStatusUpdateRequest,
    order_repository: OrderRepository = Depends(get_order_repository),
) -> OrderResponse:
    return update_order_status(order_id, request.status, order_repository)
