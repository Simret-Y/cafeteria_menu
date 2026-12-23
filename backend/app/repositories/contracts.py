from typing import Protocol

from app.core.auth import CurrentUser
from app.schemas.menu import MenuItemResponse
from app.schemas.order import OrderResponse, OrderStatus


class RepositoryUnavailableError(RuntimeError):
    """A Firestore operation failed."""


class MenuRepository(Protocol):
    def list_items(self) -> list[MenuItemResponse]: ...

    def get_item(self, item_id: str) -> MenuItemResponse | None: ...

    def update_availability(
        self,
        item_id: str,
        is_available: bool,
    ) -> MenuItemResponse | None: ...


class OrderRepository(Protocol):
    def create_order(
        self,
        order: OrderResponse,
        menu_items: dict[str, dict],
    ) -> OrderResponse: ...

    def get_order(self, order_id: str) -> OrderResponse | None: ...

    def list_orders(self, user: CurrentUser) -> list[OrderResponse]: ...

    def update_status(
        self,
        order_id: str,
        status: OrderStatus,
    ) -> OrderResponse | None: ...
