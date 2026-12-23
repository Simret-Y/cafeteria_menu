import unittest
from copy import deepcopy
from datetime import datetime, timezone

from firebase_admin import firestore
from google.api_core.exceptions import ServiceUnavailable

from app.core.auth import CurrentUser
from app.repositories.contracts import RepositoryUnavailableError
from app.repositories.menu_repository import FirestoreMenuRepository
from app.repositories.order_repository import FirestoreOrderRepository
from app.schemas.order import OrderItemResponse, OrderResponse


def _resolve_server_timestamps(data: dict) -> dict:
    now = datetime.now(timezone.utc)
    return {
        key: now if value is firestore.SERVER_TIMESTAMP else deepcopy(value)
        for key, value in data.items()
    }


class FakeSnapshot:
    def __init__(self, document_id: str, data: dict | None) -> None:
        self.id = document_id
        self._data = deepcopy(data)
        self.exists = data is not None

    def to_dict(self) -> dict | None:
        return deepcopy(self._data)


class FakeDocumentReference:
    def __init__(self, collection: "FakeCollection", document_id: str) -> None:
        self._collection = collection
        self.id = document_id

    def get(self) -> FakeSnapshot:
        if self._collection.failure is not None:
            raise self._collection.failure
        return FakeSnapshot(self.id, self._collection.documents.get(self.id))

    def set(self, data: dict) -> None:
        if self._collection.failure is not None:
            raise self._collection.failure
        self._collection.documents[self.id] = _resolve_server_timestamps(data)

    def update(self, updates: dict) -> None:
        if self._collection.failure is not None:
            raise self._collection.failure
        if self.id not in self._collection.documents:
            from google.api_core.exceptions import NotFound

            raise NotFound("Document does not exist")
        self._collection.documents[self.id].update(
            _resolve_server_timestamps(updates)
        )


class FakeQuery:
    def __init__(self, collection: "FakeCollection", filter_value) -> None:
        self._collection = collection
        self._filter = filter_value

    def stream(self) -> list[FakeSnapshot]:
        if self._collection.failure is not None:
            raise self._collection.failure
        return [
            FakeSnapshot(document_id, data)
            for document_id, data in self._collection.documents.items()
            if data.get(self._filter.field_path) == self._filter.value
        ]


class FakeCollection:
    def __init__(self) -> None:
        self.documents: dict[str, dict] = {}
        self.failure: Exception | None = None

    def document(self, document_id: str) -> FakeDocumentReference:
        return FakeDocumentReference(self, document_id)

    def stream(self) -> list[FakeSnapshot]:
        if self.failure is not None:
            raise self.failure
        return [
            FakeSnapshot(document_id, data)
            for document_id, data in self.documents.items()
        ]

    def where(self, *, filter) -> FakeQuery:
        return FakeQuery(self, filter)


class FakeFirestoreClient:
    def __init__(self) -> None:
        self.collections: dict[str, FakeCollection] = {}

    def collection(self, name: str) -> FakeCollection:
        return self.collections.setdefault(name, FakeCollection())


class FirestoreRepositoryTests(unittest.TestCase):
    def setUp(self) -> None:
        self.client = FakeFirestoreClient()
        self.menu = FirestoreMenuRepository(self.client)
        self.orders = FirestoreOrderRepository(self.client)
        self.client.collection("menuItems").documents["burger_01"] = {
            "name": "Chicken Burger",
            "description": "Fresh chicken burger",
            "price": 250.0,
            "imageUrl": None,
            "category": "Fast Food",
            "isAvailable": True,
            "preparationTime": 15,
        }

    def _order(
        self,
        order_id: str = "order_test",
        user_id: str = "customer_test",
    ) -> OrderResponse:
        now = datetime.now(timezone.utc)
        return OrderResponse(
            id=order_id,
            userId=user_id,
            items=[
                OrderItemResponse(
                    menuItemId="burger_01",
                    name="Chicken Burger",
                    unitPrice=250,
                    quantity=2,
                    subtotal=500,
                )
            ],
            totalAmount=500,
            status="pending",
            estimatedWaitMinutes=15,
            pickupToken="pickup_test",
            createdAt=now,
            updatedAt=now,
        )

    def test_menu_retrieval_uses_firestore_document_id_and_canonical_fields(
        self,
    ) -> None:
        items = self.menu.list_items()
        item = self.menu.get_item("burger_01")

        self.assertEqual(items[0].id, "burger_01")
        self.assertEqual(items[0].preparationTime, 15)
        self.assertEqual(item.price, 250)
        self.assertIsNone(self.menu.get_item("missing"))

    def test_menu_availability_update_persists_and_returns_updated_item(
        self,
    ) -> None:
        item = self.menu.update_availability("burger_01", False)

        self.assertFalse(item.isAvailable)
        self.assertFalse(
            self.client.collection("menuItems").documents["burger_01"][
                "isAvailable"
            ]
        )
        self.assertIsNone(self.menu.update_availability("missing", False))

    def test_menu_repository_failure_is_explicit(self) -> None:
        self.client.collection("menuItems").failure = ServiceUnavailable(
            "Firestore unavailable"
        )

        with self.assertRaises(RepositoryUnavailableError):
            self.menu.list_items()

    def test_order_creation_persists_response_and_canonical_nested_menu_item(
        self,
    ) -> None:
        saved = self.orders.create_order(
            self._order(),
            {
                "burger_01": {
                    "id": "burger_01",
                    "name": "Chicken Burger",
                    "price": 250.0,
                    "preparationTime": 15,
                }
            },
        )
        stored = self.client.collection("orders").documents["order_test"]

        self.assertEqual(saved.id, "order_test")
        self.assertEqual(stored["items"][0]["menuItemId"], "burger_01")
        self.assertEqual(stored["items"][0]["menuItem"]["name"], "Chicken Burger")
        self.assertEqual(stored["items"][0]["unitPrice"], 250)
        self.assertEqual(stored["totalAmount"], 500)
        self.assertEqual(stored["totalPrice"], 500)
        self.assertIsInstance(stored["createdAt"], datetime)

    def test_order_retrieval_and_customer_scoped_listing(self) -> None:
        first = self._order("first", "customer_test")
        other = self._order("other", "other_customer")
        self.orders.create_order(first, {"burger_01": {"id": "burger_01"}})
        self.orders.create_order(other, {"burger_01": {"id": "burger_01"}})

        customer_orders = self.orders.list_orders(
            CurrentUser(uid="customer_test", role="customer")
        )
        staff_orders = self.orders.list_orders(
            CurrentUser(uid="staff_test", role="staff")
        )

        self.assertEqual(self.orders.get_order("first").id, "first")
        self.assertIsNone(self.orders.get_order("missing"))
        self.assertEqual([order.id for order in customer_orders], ["first"])
        self.assertEqual({order.id for order in staff_orders}, {"first", "other"})

    def test_existing_tinsae_order_shape_maps_to_rest_api_contract(self) -> None:
        self.client.collection("orders").documents["legacy_order"] = {
            "userId": "customer_test",
            "items": [
                {
                    "menuItemId": "burger_01",
                    "quantity": 2,
                    "menuItem": {"name": "Chicken Burger", "price": 250},
                }
            ],
            "totalAmount": 500,
            "status": "placed",
            "estimatedWaitMinutes": 15,
            "pickupToken": "pickup_legacy",
            "createdAt": datetime.now(timezone.utc),
            "updatedAt": datetime.now(timezone.utc),
        }

        order = self.orders.get_order("legacy_order")

        self.assertEqual(order.status, "pending")
        self.assertEqual(order.items[0].name, "Chicken Burger")
        self.assertEqual(order.items[0].unitPrice, 250)
        self.assertEqual(order.items[0].subtotal, 500)

    def test_order_status_update_persists_and_missing_order_returns_none(self) -> None:
        self.orders.create_order(
            self._order(),
            {"burger_01": {"id": "burger_01"}},
        )

        updated = self.orders.update_status("order_test", "accepted")

        self.assertEqual(updated.status, "accepted")
        self.assertEqual(
            self.client.collection("orders").documents["order_test"]["status"],
            "accepted",
        )
        self.assertIsNone(self.orders.update_status("missing", "ready"))

    def test_order_repository_failures_are_explicit(self) -> None:
        self.client.collection("orders").failure = ServiceUnavailable(
            "Firestore unavailable"
        )

        with self.assertRaises(RepositoryUnavailableError):
            self.orders.get_order("order_test")
