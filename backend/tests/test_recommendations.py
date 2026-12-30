import json
import logging
import unittest
from unittest.mock import patch

from fastapi.testclient import TestClient

from app.core.auth import CurrentUser, get_current_user
from app.core.dependencies import get_menu_repository
from app.main import app
from app.repositories.contracts import RepositoryUnavailableError
from app.schemas.menu import MenuItemResponse


class FakeMenuRepository:
    def __init__(self, items: list[MenuItemResponse] | None = None) -> None:
        self._items = list(items) if items is not None else []

    def list_items(self) -> list[MenuItemResponse]:
        return list(self._items)

    def get_item(self, item_id: str) -> MenuItemResponse | None:
        for item in self._items:
            if item.id == item_id:
                return item
        return None

    def update_availability(
        self,
        item_id: str,
        is_available: bool,
    ) -> MenuItemResponse | None:
        for index, item in enumerate(self._items):
            if item.id == item_id:
                updated = item.model_copy(update={"isAvailable": is_available})
                self._items[index] = updated
                return updated
        return None


def _sample_menu() -> list[MenuItemResponse]:
    return [
        MenuItemResponse(
            id="menu_001",
            name="Chicken Sandwich",
            description="Grilled chicken breast with lettuce, tomato, and garlic mayo.",
            price=150,
            imageUrl="https://example.com/sandwich.png",
            category="Meals",
            isAvailable=True,
            preparationTime=10,
        ),
        MenuItemResponse(
            id="menu_002",
            name="Peanut Pasta",
            description="Penne pasta tossed with roasted peanuts and spicy tomato sauce.",
            price=220,
            imageUrl="https://example.com/pasta.png",
            category="Meals",
            isAvailable=True,
            preparationTime=12,
        ),
        MenuItemResponse(
            id="menu_003",
            name="Veggie Wrap",
            description="Fresh veggie wrap with hummus, spinach, and cucumber.",
            price=180,
            imageUrl=None,
            category="Meals",
            isAvailable=True,
            preparationTime=8,
        ),
        MenuItemResponse(
            id="menu_004",
            name="Eggplant Stew",
            description="Slow-cooked eggplant stew served with injera.",
            price=190,
            imageUrl=None,
            category="Meals",
            isAvailable=True,
            preparationTime=14,
        ),
        MenuItemResponse(
            id="menu_005",
            name="Premium Steak Plate",
            description="Grilled beef steak with roasted potatoes.",
            price=450,
            imageUrl=None,
            category="Meals",
            isAvailable=True,
            preparationTime=20,
        ),
        MenuItemResponse(
            id="menu_006",
            name="Fresh Mango Juice",
            description="Chilled mango puree with a hint of lime.",
            price=95,
            imageUrl=None,
            category="Drinks",
            isAvailable=True,
            preparationTime=5,
        ),
        MenuItemResponse(
            id="menu_007",
            name="Unavailable Rice Bowl",
            description="Steamed rice with spiced vegetables.",
            price=160,
            imageUrl=None,
            category="Meals",
            isAvailable=False,
            preparationTime=10,
        ),
        MenuItemResponse(
            id="menu_008",
            name="Scrambled Eggs",
            description="Fluffy eggs cooked with herbs and toast.",
            price=120,
            imageUrl=None,
            category="Breakfast",
            isAvailable=True,
            preparationTime=7,
        ),
    ]


class RecommendationEndpointTests(unittest.TestCase):
    def setUp(self) -> None:
        self.client = TestClient(app)
        self.menu_repository = FakeMenuRepository(_sample_menu())
        self.user = CurrentUser(uid="user_sensitive_uid", role="customer")
        app.dependency_overrides[get_current_user] = lambda: self.user
        app.dependency_overrides[get_menu_repository] = lambda: self.menu_repository

    def tearDown(self) -> None:
        self.client.close()
        app.dependency_overrides.clear()

    def test_successful_gemini_recommendation_and_response_schema(self) -> None:
        ai_payload = json.dumps(
            {
                "items": [
                    {
                        "menuItemId": "menu_001",
                        "reason": "Matches your preferred category and budget.",
                    },
                    {
                        "menuItemId": "menu_003",
                        "reason": "Quick meal within your price limit.",
                    },
                ]
            }
        )
        with patch.dict("os.environ", {"GEMINI_API_KEY": "fake-test-key"}, clear=False), patch(
            "app.services.recommendation_service._call_gemini",
            return_value=ai_payload,
        ) as mock_gemini:
            response = self.client.post(
                "/api/v1/recommendations",
                json={
                    "preferredCategories": ["Meals"],
                    "maxPrice": 250,
                    "excludedIngredients": [],
                },
            )

        self.assertEqual(response.status_code, 200)
        body = response.json()
        self.assertEqual(set(body.keys()), {"items", "source"})
        self.assertEqual(body["source"], "gemini")
        self.assertEqual(len(body["items"]), 2)
        for item in body["items"]:
            self.assertEqual(set(item.keys()), {"menuItemId", "reason"})
        self.assertEqual(body["items"][0]["menuItemId"], "menu_001")
        self.assertEqual(body["items"][1]["menuItemId"], "menu_003")
        mock_gemini.assert_called_once()

    def test_missing_gemini_api_key_uses_fallback_without_calling_gemini(self) -> None:
        with patch.dict("os.environ", {"GEMINI_API_KEY": ""}, clear=False), patch(
            "app.services.recommendation_service._call_gemini"
        ) as mock_gemini:
            response = self.client.post(
                "/api/v1/recommendations",
                json={
                    "preferredCategories": ["Meals"],
                    "maxPrice": 250,
                    "excludedIngredients": [],
                },
            )

        self.assertEqual(response.status_code, 200)
        body = response.json()
        self.assertEqual(body["source"], "fallback")
        self.assertTrue(body["items"])
        valid_ids = {"menu_001", "menu_002", "menu_003", "menu_004"}
        self.assertTrue({item["menuItemId"] for item in body["items"]}.issubset(valid_ids))
        mock_gemini.assert_not_called()

    def test_gemini_api_failure_falls_back_and_does_not_log_secret(self) -> None:
        secret = "super-secret-gemini-key-12345"
        with patch.dict("os.environ", {"GEMINI_API_KEY": secret}, clear=False), patch(
            "app.services.recommendation_service._call_gemini",
            side_effect=RuntimeError("Upstream Gemini service error"),
        ), self.assertLogs("app.services.recommendation_service", level=logging.WARNING) as logs:
            response = self.client.post(
                "/api/v1/recommendations",
                json={
                    "preferredCategories": ["Meals"],
                    "maxPrice": 250,
                    "excludedIngredients": [],
                },
            )

        self.assertEqual(response.status_code, 200)
        body = response.json()
        self.assertEqual(body["source"], "fallback")
        self.assertTrue(body["items"])
        combined_logs = "\n".join(logs.output)
        self.assertNotIn(secret, combined_logs)
        self.assertNotIn("user_sensitive_uid", combined_logs)

    def test_gemini_timeout_falls_back(self) -> None:
        with patch.dict("os.environ", {"GEMINI_API_KEY": "fake-test-key"}, clear=False), patch(
            "app.services.recommendation_service._call_gemini",
            side_effect=TimeoutError("Request timed out"),
        ):
            response = self.client.post(
                "/api/v1/recommendations",
                json={"preferredCategories": ["Meals"], "maxPrice": 250, "excludedIngredients": []},
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["source"], "fallback")
        self.assertTrue(response.json()["items"])

    def test_invalid_or_malformed_gemini_responses_fall_back(self) -> None:
        malformed_responses = [
            "",
            "not valid json at all",
            "[]",
            "{}",
            json.dumps({"items": "not-a-list"}),
            json.dumps({"items": [{"menuItemId": "", "reason": "bad"}]}),
            json.dumps({"items": [{"menuItemId": "menu_001"}]}),
            json.dumps({"items": [123, None]}),
        ]
        for raw_response in malformed_responses:
            with self.subTest(raw_response=raw_response):
                with patch.dict(
                    "os.environ",
                    {"GEMINI_API_KEY": "fake-test-key"},
                    clear=False,
                ), patch(
                    "app.services.recommendation_service._call_gemini",
                    return_value=raw_response,
                ):
                    response = self.client.post(
                        "/api/v1/recommendations",
                        json={
                            "preferredCategories": ["Meals"],
                            "maxPrice": 250,
                            "excludedIngredients": [],
                        },
                    )

                self.assertEqual(response.status_code, 200)
                body = response.json()
                self.assertEqual(body["source"], "fallback")
                self.assertTrue(body["items"])

    def test_empty_menu_returns_empty_result_without_calling_gemini(self) -> None:
        self.menu_repository = FakeMenuRepository([])
        with patch.dict("os.environ", {"GEMINI_API_KEY": "fake-test-key"}, clear=False), patch(
            "app.services.recommendation_service._call_gemini"
        ) as mock_gemini:
            response = self.client.post(
                "/api/v1/recommendations",
                json={"preferredCategories": ["Meals"], "maxPrice": 250, "excludedIngredients": []},
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"items": [], "source": "fallback"})
        mock_gemini.assert_not_called()

    def test_no_matching_menu_items_returns_empty_result(self) -> None:
        with patch.dict("os.environ", {"GEMINI_API_KEY": "fake-test-key"}, clear=False), patch(
            "app.services.recommendation_service._call_gemini"
        ) as mock_gemini:
            response = self.client.post(
                "/api/v1/recommendations",
                json={
                    "preferredCategories": ["Desserts"],
                    "maxPrice": 50,
                    "excludedIngredients": [],
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"items": [], "source": "fallback"})
        mock_gemini.assert_not_called()

    def test_max_price_filtering_excludes_over_budget_items(self) -> None:
        captured_prompt: dict[str, str] = {}

        def fake_gemini(prompt: str, _api_key: str, _model: str, _timeout: float) -> str:
            captured_prompt["text"] = prompt
            return json.dumps(
                {
                    "items": [
                        {"menuItemId": "menu_001", "reason": "Under budget."},
                        {"menuItemId": "menu_005", "reason": "Over budget should be dropped."},
                    ]
                }
            )

        with patch.dict("os.environ", {"GEMINI_API_KEY": "fake-test-key"}, clear=False), patch(
            "app.services.recommendation_service._call_gemini",
            side_effect=fake_gemini,
        ):
            response = self.client.post(
                "/api/v1/recommendations",
                json={"preferredCategories": ["Meals"], "maxPrice": 200, "excludedIngredients": []},
            )

        self.assertEqual(response.status_code, 200)
        returned_ids = [item["menuItemId"] for item in response.json()["items"]]
        self.assertEqual(returned_ids, ["menu_001"])
        self.assertNotIn("menu_005", captured_prompt["text"])
        self.assertNotIn("menu_002", captured_prompt["text"])

    def test_preferred_category_filtering_is_case_insensitive_and_excludes_others(self) -> None:
        with patch.dict("os.environ", {"GEMINI_API_KEY": ""}, clear=False):
            response = self.client.post(
                "/api/v1/recommendations",
                json={
                    "preferredCategories": ["  drinks  "],
                    "maxPrice": 250,
                    "excludedIngredients": [],
                },
            )

        self.assertEqual(response.status_code, 200)
        body = response.json()
        self.assertEqual(body["source"], "fallback")
        self.assertEqual([item["menuItemId"] for item in body["items"]], ["menu_006"])

    def test_excluded_ingredient_filtering_uses_word_boundaries(self) -> None:
        with patch.dict("os.environ", {"GEMINI_API_KEY": ""}, clear=False):
            peanut_response = self.client.post(
                "/api/v1/recommendations",
                json={
                    "preferredCategories": ["Meals"],
                    "maxPrice": 250,
                    "excludedIngredients": ["peanut"],
                },
            )
            egg_response = self.client.post(
                "/api/v1/recommendations",
                json={
                    "preferredCategories": [],
                    "maxPrice": 250,
                    "excludedIngredients": ["egg"],
                },
            )

        peanut_ids = {item["menuItemId"] for item in peanut_response.json()["items"]}
        self.assertNotIn("menu_002", peanut_ids)
        self.assertIn("menu_001", peanut_ids)

        egg_ids = {item["menuItemId"] for item in egg_response.json()["items"]}
        self.assertNotIn("menu_008", egg_ids)  # Scrambled Eggs excluded
        self.assertIn("menu_003", egg_ids)  # Veggie Wrap NOT falsely excluded
        self.assertIn("menu_004", egg_ids)  # Eggplant Stew NOT falsely excluded

    def test_prevents_hallucinated_and_duplicate_and_unavailable_ids(self) -> None:
        ai_payload = json.dumps(
            {
                "items": [
                    {"menuItemId": "hallucinated_999", "reason": "Does not exist."},
                    {"menuItemId": "menu_007", "reason": "Unavailable item."},
                    {"menuItemId": "menu_001", "reason": "Valid option."},
                    {"menuItemId": "menu_001", "reason": "Duplicate valid option."},
                ]
            }
        )
        with patch.dict("os.environ", {"GEMINI_API_KEY": "fake-test-key"}, clear=False), patch(
            "app.services.recommendation_service._call_gemini",
            return_value=ai_payload,
        ):
            response = self.client.post(
                "/api/v1/recommendations",
                json={"preferredCategories": ["Meals"], "maxPrice": 250, "excludedIngredients": []},
            )

        self.assertEqual(response.status_code, 200)
        body = response.json()
        self.assertEqual(body["source"], "gemini")
        self.assertEqual(
            body["items"],
            [{"menuItemId": "menu_001", "reason": "Valid option."}],
        )

    def test_all_hallucinated_ids_trigger_fallback(self) -> None:
        ai_payload = json.dumps(
            {"items": [{"menuItemId": "invented_1", "reason": "Fake meal."}]}
        )
        with patch.dict("os.environ", {"GEMINI_API_KEY": "fake-test-key"}, clear=False), patch(
            "app.services.recommendation_service._call_gemini",
            return_value=ai_payload,
        ):
            response = self.client.post(
                "/api/v1/recommendations",
                json={"preferredCategories": ["Meals"], "maxPrice": 250, "excludedIngredients": []},
            )

        self.assertEqual(response.status_code, 200)
        body = response.json()
        self.assertEqual(body["source"], "fallback")
        self.assertTrue(body["items"])
        self.assertNotIn("invented_1", [item["menuItemId"] for item in body["items"]])

    def test_prompt_excludes_sensitive_user_data_and_unneeded_fields(self) -> None:
        captured_prompt: dict[str, str] = {}

        def fake_gemini(prompt: str, _api_key: str, _model: str, _timeout: float) -> str:
            captured_prompt["text"] = prompt
            return json.dumps(
                {"items": [{"menuItemId": "menu_001", "reason": "Great choice."}]}
            )

        with patch.dict("os.environ", {"GEMINI_API_KEY": "fake-test-key"}, clear=False), patch(
            "app.services.recommendation_service._call_gemini",
            side_effect=fake_gemini,
        ):
            response = self.client.post(
                "/api/v1/recommendations",
                headers={"Authorization": "Bearer secret-client-token"},
                json={"preferredCategories": ["Meals"], "maxPrice": 250, "excludedIngredients": []},
            )

        self.assertEqual(response.status_code, 200)
        prompt = captured_prompt["text"]
        self.assertNotIn("user_sensitive_uid", prompt)
        self.assertNotIn("secret-client-token", prompt)
        self.assertNotIn("imageUrl", prompt)
        self.assertNotIn("https://example.com/sandwich.png", prompt)
        self.assertIn("Chicken Sandwich", prompt)

    def test_invalid_request_data_returns_422(self) -> None:
        invalid_bodies = [
            {"maxPrice": -10},
            {"maxPrice": 0},
            {"maxPrice": "expensive"},
            {"preferredCategories": "Meals"},
            {"preferredCategories": [123]},
            {"preferredCategories": ["x" * 101]},
            {"excludedIngredients": "peanuts"},
            {"excludedIngredients": [True]},
        ]
        for body in invalid_bodies:
            with self.subTest(body=body):
                response = self.client.post("/api/v1/recommendations", json=body)
                self.assertEqual(response.status_code, 422)

    def test_missing_bearer_token_returns_401(self) -> None:
        app.dependency_overrides.pop(get_current_user, None)
        response = self.client.post(
            "/api/v1/recommendations",
            json={"preferredCategories": ["Meals"], "maxPrice": 250, "excludedIngredients": []},
        )
        self.assertEqual(response.status_code, 401)

    def test_repository_unavailable_returns_503(self) -> None:
        class BrokenMenuRepository(FakeMenuRepository):
            def list_items(self) -> list[MenuItemResponse]:
                raise RepositoryUnavailableError("Firestore unavailable")

        self.menu_repository = BrokenMenuRepository()
        response = self.client.post(
            "/api/v1/recommendations",
            json={"preferredCategories": ["Meals"], "maxPrice": 250, "excludedIngredients": []},
        )
        self.assertEqual(response.status_code, 503)

    def test_fenced_json_response_from_gemini_is_accepted(self) -> None:
        fenced = (
            "```json\n"
            '{"items": [{"menuItemId": "menu_003", "reason": "Light veggie wrap."}]}\n'
            "```"
        )
        with patch.dict("os.environ", {"GEMINI_API_KEY": "fake-test-key"}, clear=False), patch(
            "app.services.recommendation_service._call_gemini",
            return_value=fenced,
        ):
            response = self.client.post(
                "/api/v1/recommendations",
                json={"preferredCategories": ["Meals"], "maxPrice": 250, "excludedIngredients": []},
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["source"], "gemini")
        self.assertEqual(response.json()["items"][0]["menuItemId"], "menu_003")
