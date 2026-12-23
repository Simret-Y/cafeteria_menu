from firebase_admin import firestore
from google.api_core.exceptions import GoogleAPICallError, NotFound
from google.cloud.firestore_v1.base_query import FieldFilter

from app.core.auth import CurrentUser
from app.repositories.contracts import (
    OrderRepository,
    RepositoryUnavailableError,
)
from app.schemas.order import OrderResponse, OrderStatus


class FirestoreOrderRepository(OrderRepository):
    def __init__(self, client) -> None:
        self._orders = client.collection("orders")

    def create_order(
        self,
        order: OrderResponse,
        menu_items: dict[str, dict],
    ) -> OrderResponse:
        order_data = order.model_dump(
            exclude={"id", "createdAt", "updatedAt"},
        )
        order_data["totalPrice"] = order.totalAmount
        order_data["items"] = [
            {
                **line_item.model_dump(),
                "menuItem": menu_items[line_item.menuItemId],
            }
            for line_item in order.items
        ]
        order_data["createdAt"] = firestore.SERVER_TIMESTAMP
        order_data["updatedAt"] = firestore.SERVER_TIMESTAMP

        try:
            reference = self._orders.document(order.id)
            reference.set(order_data)
            return self._order_from_document(reference.get())
        except GoogleAPICallError as error:
            raise RepositoryUnavailableError(
                "Could not save the order to Firestore."
            ) from error

    def get_order(self, order_id: str) -> OrderResponse | None:
        try:
            document = self._orders.document(order_id).get()
            return self._order_from_document(document) if document.exists else None
        except GoogleAPICallError as error:
            raise RepositoryUnavailableError(
                "Could not retrieve the order from Firestore."
            ) from error

    def list_orders(self, user: CurrentUser) -> list[OrderResponse]:
        try:
            query = self._orders
            if user.role == "customer":
                query = query.where(
                    filter=FieldFilter("userId", "==", user.uid)
                )
            orders = [self._order_from_document(doc) for doc in query.stream()]
        except GoogleAPICallError as error:
            raise RepositoryUnavailableError(
                "Could not retrieve orders from Firestore."
            ) from error
        return sorted(
            orders,
            key=lambda order: order.createdAt,
            reverse=True,
        )

    def update_status(
        self,
        order_id: str,
        status: OrderStatus,
    ) -> OrderResponse | None:
        reference = self._orders.document(order_id)
        try:
            if not reference.get().exists:
                return None
            reference.update(
                {
                    "status": status,
                    "updatedAt": firestore.SERVER_TIMESTAMP,
                }
            )
            return self._order_from_document(reference.get())
        except NotFound:
            return None
        except GoogleAPICallError as error:
            raise RepositoryUnavailableError(
                "Could not update order status in Firestore."
            ) from error

    @staticmethod
    def _order_from_document(document) -> OrderResponse:
        data = document.to_dict() or {}
        raw_status = data.get("status")
        if raw_status == "placed":
            data["status"] = "pending"
        elif raw_status == "pickedup":
            data["status"] = "completed"
        raw_items = data.get("items", [])
        if isinstance(raw_items, list):
            data["items"] = [
                FirestoreOrderRepository._item_from_document(item)
                for item in raw_items
            ]
        return OrderResponse.model_validate({**data, "id": document.id})

    @staticmethod
    def _item_from_document(item: dict) -> dict:
        normalized = dict(item)
        menu_item = normalized.get("menuItem")
        if isinstance(menu_item, dict):
            normalized.setdefault("name", menu_item.get("name"))
            normalized.setdefault("unitPrice", menu_item.get("price"))
        unit_price = normalized.get("unitPrice")
        quantity = normalized.get("quantity")
        if (
            "subtotal" not in normalized
            and isinstance(unit_price, (int, float))
            and isinstance(quantity, int)
        ):
            normalized["subtotal"] = unit_price * quantity
        return normalized
