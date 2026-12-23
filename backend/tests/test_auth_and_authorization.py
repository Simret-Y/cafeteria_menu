import unittest
from unittest.mock import patch

from fastapi.testclient import TestClient
from firebase_admin import auth

from app.core.dependencies import get_menu_repository, get_order_repository
from app.main import app


class _Profile:
    def __init__(self, data: dict | None) -> None:
        self.exists = data is not None
        self._data = data

    def to_dict(self) -> dict | None:
        return self._data


class _UsersCollection:
    def __init__(self, profile: _Profile) -> None:
        self._profile = profile

    def document(self, _uid: str) -> "_UsersCollection":
        return self

    def get(self) -> _Profile:
        return self._profile


class _ProfileFirestore:
    def __init__(self, profile: _Profile) -> None:
        self._profile = profile

    def collection(self, name: str) -> _UsersCollection:
        if name != "users":
            raise AssertionError(f"Unexpected collection: {name}")
        return _UsersCollection(self._profile)


class _EmptyOrderRepository:
    def __init__(self) -> None:
        self.last_user = None

    def list_orders(self, _user) -> list:
        self.last_user = _user
        return []


class _MenuRepository:
    def list_items(self) -> list:
        return []

    def get_item(self, _item_id: str):
        return None

    def update_availability(self, _item_id: str, _is_available: bool):
        return None


class FirebaseAuthTests(unittest.TestCase):
    def setUp(self) -> None:
        self.client = TestClient(app)
        self.orders = _EmptyOrderRepository()
        app.dependency_overrides[get_order_repository] = (
            lambda: self.orders
        )
        app.dependency_overrides[get_menu_repository] = lambda: _MenuRepository()

    def tearDown(self) -> None:
        self.client.close()
        app.dependency_overrides.clear()

    def _request_orders(self, token: str | None = "test-token"):
        headers = {"Authorization": f"Bearer {token}"} if token else {}
        return self.client.get("/api/v1/orders", headers=headers)

    def _mock_identity(self, profile: dict | None, decoded_token: dict):
        return (
            patch(
                "app.core.auth.get_firebase_app",
                return_value=object(),
            ),
            patch(
                "app.core.auth.get_firestore_client",
                return_value=_ProfileFirestore(_Profile(profile)),
            ),
            patch(
                "app.core.auth.auth.verify_id_token",
                return_value=decoded_token,
            ),
        )

    def test_valid_bearer_token_verifies_uid_and_uses_firestore_role(self) -> None:
        verify_patch, firestore_patch, token_patch = self._mock_identity(
            {"role": "customer"},
            {"uid": "verified_uid", "role": "manager"},
        )
        with verify_patch, firestore_patch, token_patch as verify:
            response = self._request_orders()

        self.assertEqual(response.status_code, 200)
        verify.assert_called_once()
        self.assertEqual(verify.call_args.args[0], "test-token")
        self.assertEqual(verify.call_args.kwargs["app"].__class__, object)
        self.assertTrue(verify.call_args.kwargs["check_revoked"])
        self.assertEqual(self.orders.last_user.uid, "verified_uid")

    def test_malformed_authorization_scheme_returns_401(self) -> None:
        response = self.client.get(
            "/api/v1/orders",
            headers={"Authorization": "Basic not-a-bearer-token"},
        )
        self.assertEqual(response.status_code, 401)

    def test_missing_bearer_token_returns_401(self) -> None:
        response = self._request_orders(token=None)
        self.assertEqual(response.status_code, 401)

    def test_invalid_token_returns_401(self) -> None:
        with patch(
            "app.core.auth.get_firebase_app",
            return_value=object(),
        ), patch(
            "app.core.auth.auth.verify_id_token",
            side_effect=auth.InvalidIdTokenError("invalid"),
        ):
            response = self._request_orders()

        self.assertEqual(response.status_code, 401)

    def test_expired_token_returns_401(self) -> None:
        with patch(
            "app.core.auth.get_firebase_app",
            return_value=object(),
        ), patch(
            "app.core.auth.auth.verify_id_token",
            side_effect=auth.ExpiredIdTokenError(
                "expired",
                ValueError("expired"),
            ),
        ):
            response = self._request_orders()

        self.assertEqual(response.status_code, 401)

    def test_missing_user_profile_returns_403(self) -> None:
        verify_patch, firestore_patch, token_patch = self._mock_identity(
            None,
            {"uid": "verified_uid"},
        )
        with verify_patch, firestore_patch, token_patch:
            response = self._request_orders()

        self.assertEqual(response.status_code, 403)

    def test_invalid_user_role_returns_403(self) -> None:
        verify_patch, firestore_patch, token_patch = self._mock_identity(
            {"role": "administrator"},
            {"uid": "verified_uid"},
        )
        with verify_patch, firestore_patch, token_patch:
            response = self._request_orders()

        self.assertEqual(response.status_code, 403)

    def test_claim_role_cannot_override_firestore_customer_role(self) -> None:
        verify_patch, firestore_patch, token_patch = self._mock_identity(
            {"role": "customer"},
            {"uid": "verified_uid", "role": "manager"},
        )
        with verify_patch, firestore_patch, token_patch:
            response = self.client.patch(
                "/api/v1/menu/burger_01/availability",
                json={"isAvailable": False},
                headers={"Authorization": "Bearer test-token"},
            )

        self.assertEqual(response.status_code, 403)
