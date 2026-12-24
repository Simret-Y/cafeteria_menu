import unittest
from datetime import datetime, timezone

from fastapi.testclient import TestClient

from app.core.auth import CurrentUser, get_current_user
from app.core.dependencies import get_menu_repository, get_order_repository
from app.main import app
from app.schemas.menu import MenuItemResponse
from app.schemas.order import OrderResponse


class FakeMenuRepository:
    def __init__(self) -> None:
        self.items = {
            "burger_01": MenuItemResponse(
                id="burger_01",
                name="Chicken Burger",
                description="Fresh chicken burger",
                price=250,
                imageUrl=None,
                category="Fast Food",
                isAvailable=True,
                preparationTime=15,
            ),
        }

    def list_items(self) -> list[MenuItemResponse]:
        return list(self.items.values())

    def get_item(self, item_id: str) -> MenuItemResponse | None:
        return self.items.get(item_id)

    def update_availability(
        self,
        item_id: str,
        is_available: bool,
    ) -> MenuItemResponse | None:
        item = self.items.get(item_id)
        if item is None:
            return None
        updated = item.model_copy(update={"isAvailable": is_available})
        self.items[item_id] = updated
        return updated


class FakeOrderRepository:
    def __init__(self) -> None:
        self.orders: dict[str, OrderResponse] = {}

    def create_order(
        self,
        order: OrderResponse,
        _menu_items: dict[str, dict],
    ) -> OrderResponse:
        self.orders[order.id] = order
        return order

    def get_order(self, order_id: str) -> OrderResponse | None:
        return self.orders.get(order_id)

    def list_orders(self, user: CurrentUser) -> list[OrderResponse]:
        orders = list(self.orders.values())
        if user.role == "customer":
            orders = [order for order in orders if order.userId == user.uid]
        return orders

    def update_status(
        self,
        order_id: str,
        status: str,
    ) -> OrderResponse | None:
        order = self.orders.get(order_id)
        if order is None:
            return None
        updated = order.model_copy(
            update={"status": status, "updatedAt": datetime.now(timezone.utc)}
        )
        self.orders[order_id] = updated
        return updated


class ApiUpdateTests(unittest.TestCase):
    def setUp(self) -> None:
        self.client = TestClient(app)
        self.menu_repository = FakeMenuRepository()
        self.order_repository = FakeOrderRepository()
        self.user = CurrentUser(uid="user_test", role="customer")
        app.dependency_overrides[get_current_user] = lambda: self.user
        app.dependency_overrides[get_menu_repository] = lambda: self.menu_repository
        app.dependency_overrides[get_order_repository] = (
            lambda: self.order_repository
        )

    def tearDown(self) -> None:
        self.client.close()
        app.dependency_overrides.clear()

    def test_public_menu_get_endpoints(self) -> None:
        response = self.client.get("/api/v1/menu")
        item_response = self.client.get("/api/v1/menu/burger_01")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["items"][0]["preparationTime"], 15)
        self.assertEqual(item_response.status_code, 200)
        self.assertEqual(item_response.json()["id"], "burger_01")

    def test_customer_order_submission_uses_backend_price_and_response_shape(
        self,
    ) -> None:
        response = self.client.post(
            "/api/v1/orders",
            json={
                "customerName": "Customer",
                "phoneNumber": "0911223344",
                "pickupNote": "",
                "paymentMethod": "counter",
                "totalAmount": 1,
                "items": [
                    {
                        "menuItemId": "burger_01",
                        "quantity": 2,
                        "unitPrice": 1,
                    }
                ],
            },
        )

        self.assertEqual(response.status_code, 201)
        order = response.json()
        self.assertEqual(order["userId"], "user_test")
        self.assertEqual(order["totalAmount"], 500)
        self.assertEqual(order["items"][0]["unitPrice"], 250)
        self.assertEqual(order["items"][0]["subtotal"], 500)
        self.assertEqual(order["estimatedWaitMinutes"], 15)
        self.assertTrue(order["pickupToken"])

    def test_unavailable_menu_item_rejects_order(self) -> None:
        self.menu_repository.update_availability("burger_01", False)

        response = self.client.post(
            "/api/v1/orders",
            json={"items": [{"menuItemId": "burger_01", "quantity": 1}]},
        )

        self.assertEqual(response.status_code, 409)

    def test_missing_menu_item_rejects_order(self) -> None:
        response = self.client.post(
            "/api/v1/orders",
            json={"items": [{"menuItemId": "missing", "quantity": 1}]},
        )

        self.assertEqual(response.status_code, 404)

    def test_invalid_order_submission_returns_validation_error(self) -> None:
        for body in (
            {},
            {"items": []},
            {"items": [{"menuItemId": "burger_01", "quantity": 0}]},
            {"items": [{"menuItemId": "burger_01", "quantity": "many"}]},
        ):
            with self.subTest(body=body):
                response = self.client.post("/api/v1/orders", json=body)
                self.assertEqual(response.status_code, 422)

    def test_customer_can_only_list_and_retrieve_their_own_orders(self) -> None:
        own_order = OrderResponse(
            id="own_order",
            userId="user_test",
            items=[],
            totalAmount=0,
            status="pending",
            estimatedWaitMinutes=0,
            pickupToken="pickup_own",
            createdAt=datetime.now(timezone.utc),
            updatedAt=datetime.now(timezone.utc),
        )
        other_order = own_order.model_copy(
            update={"id": "other_order", "userId": "another_user"}
        )
        self.order_repository.orders.update(
            {own_order.id: own_order, other_order.id: other_order}
        )

        list_response = self.client.get("/api/v1/orders")
        own_response = self.client.get("/api/v1/orders/own_order")
        other_response = self.client.get("/api/v1/orders/other_order")

        self.assertEqual([o["id"] for o in list_response.json()["items"]], ["own_order"])
        self.assertEqual(own_response.status_code, 200)
        self.assertEqual(other_response.status_code, 404)

    def test_all_order_statuses_are_accepted_by_staff(self) -> None:
        self.user = CurrentUser(uid="staff_test", role="staff")
        order = OrderResponse(
            id="order_test",
            userId="customer_test",
            items=[],
            totalAmount=0,
            status="pending",
            estimatedWaitMinutes=0,
            pickupToken="pickup_test",
            createdAt=datetime.now(timezone.utc),
            updatedAt=datetime.now(timezone.utc),
        )
        self.order_repository.orders[order.id] = order

        for order_status in (
            "accepted",
            "preparing",
            "ready",
            "completed",
        ):
            with self.subTest(status=order_status):
                response = self.client.patch(
                    "/api/v1/orders/order_test/status",
                    json={"status": order_status},
                )
                self.assertEqual(response.status_code, 200)
                self.assertEqual(response.json()["status"], order_status)

    def test_invalid_order_status_returns_validation_error(self) -> None:
        self.user = CurrentUser(uid="staff_test", role="staff")
        order = OrderResponse(
            id="order_test",
            userId="customer_test",
            items=[],
            totalAmount=0,
            status="pending",
            estimatedWaitMinutes=0,
            pickupToken="pickup_test",
            createdAt=datetime.now(timezone.utc),
            updatedAt=datetime.now(timezone.utc),
        )
        self.order_repository.orders[order.id] = order

        response = self.client.patch(
            "/api/v1/orders/order_test/status",
            json={"status": "in_progress"},
        )

        self.assertEqual(response.status_code, 422)
        self.assertEqual(self.order_repository.orders["order_test"].status, "pending")

    def test_invalid_order_status_transition_returns_conflict(self) -> None:
        self.user = CurrentUser(uid="staff_test", role="staff")
        order = OrderResponse(
            id="order_test",
            userId="customer_test",
            items=[],
            totalAmount=0,
            status="pending",
            estimatedWaitMinutes=0,
            pickupToken="pickup_test",
            createdAt=datetime.now(timezone.utc),
            updatedAt=datetime.now(timezone.utc),
        )
        self.order_repository.orders[order.id] = order

        response = self.client.patch(
            "/api/v1/orders/order_test/status",
            json={"status": "completed"},
        )

        self.assertEqual(response.status_code, 409)
        self.assertEqual(self.order_repository.orders["order_test"].status, "pending")

    def test_missing_order_status_update_returns_not_found(self) -> None:
        self.user = CurrentUser(uid="staff_test", role="staff")
        response = self.client.patch(
            "/api/v1/orders/missing/status",
            json={"status": "ready"},
        )

        self.assertEqual(response.status_code, 404)

    def test_invalid_order_status_request_bodies_return_validation_error(
        self,
    ) -> None:
        self.user = CurrentUser(uid="staff_test", role="staff")
        for body in ({}, {"status": None}, [], "ready"):
            with self.subTest(body=body):
                response = self.client.patch(
                    "/api/v1/orders/order_test/status",
                    json=body,
                )
                self.assertEqual(response.status_code, 422)

    def test_manager_can_update_menu_availability(self) -> None:
        self.user = CurrentUser(uid="manager_test", role="manager")
        response = self.client.patch(
            "/api/v1/menu/burger_01/availability",
            json={"isAvailable": False},
        )

        self.assertEqual(response.status_code, 200)
        self.assertFalse(response.json()["isAvailable"])

    def test_staff_is_denied_menu_availability_update(self) -> None:
        self.user = CurrentUser(uid="staff_test", role="staff")
        response = self.client.patch(
            "/api/v1/menu/burger_01/availability",
            json={"isAvailable": False},
        )

        self.assertEqual(response.status_code, 403)

    def test_customer_is_denied_staff_order_status_update(self) -> None:
        response = self.client.patch(
            "/api/v1/orders/order_test/status",
            json={"status": "ready"},
        )

        self.assertEqual(response.status_code, 403)

    def test_missing_menu_item_returns_not_found(self) -> None:
        self.user = CurrentUser(uid="manager_test", role="manager")
        response = self.client.patch(
            "/api/v1/menu/missing/availability",
            json={"isAvailable": False},
        )

        self.assertEqual(response.status_code, 404)

    def test_invalid_menu_availability_request_bodies_return_validation_error(
        self,
    ) -> None:
        self.user = CurrentUser(uid="manager_test", role="manager")
        for body in ({}, {"isAvailable": "false"}, {"isAvailable": 0}, []):
            with self.subTest(body=body):
                response = self.client.patch(
                    "/api/v1/menu/burger_01/availability",
                    json=body,
                )
                self.assertEqual(response.status_code, 422)

    def test_cors_preflight_allows_patch(self) -> None:
        response = self.client.options(
            "/api/v1/orders/order_test/status",
            headers={
                "Origin": "http://localhost:3000",
                "Access-Control-Request-Method": "PATCH",
                "Access-Control-Request-Headers": "content-type",
            },
        )

        self.assertEqual(response.status_code, 200)
        self.assertIn("PATCH", response.headers["access-control-allow-methods"])

    def test_firestore_repository_failure_returns_service_unavailable(self) -> None:
        class BrokenRepository(FakeMenuRepository):
            def list_items(self) -> list[MenuItemResponse]:
                from app.repositories.contracts import RepositoryUnavailableError

                raise RepositoryUnavailableError("Firestore unavailable")

        self.menu_repository = BrokenRepository()
        response = self.client.get("/api/v1/menu")

        self.assertEqual(response.status_code, 503)
