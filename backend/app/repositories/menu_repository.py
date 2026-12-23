from firebase_admin import firestore
from google.api_core.exceptions import GoogleAPICallError, NotFound

from app.repositories.contracts import (
    MenuRepository,
    RepositoryUnavailableError,
)
from app.schemas.menu import MenuItemResponse


class FirestoreMenuRepository(MenuRepository):
    def __init__(self, client) -> None:
        self._items = client.collection("menuItems")

    def list_items(self) -> list[MenuItemResponse]:
        try:
            return [self._item_from_document(doc) for doc in self._items.stream()]
        except GoogleAPICallError as error:
            raise RepositoryUnavailableError(
                "Could not retrieve menu items from Firestore."
            ) from error

    def get_item(self, item_id: str) -> MenuItemResponse | None:
        try:
            document = self._items.document(item_id).get()
            return self._item_from_document(document) if document.exists else None
        except GoogleAPICallError as error:
            raise RepositoryUnavailableError(
                "Could not retrieve the menu item from Firestore."
            ) from error

    def update_availability(
        self,
        item_id: str,
        is_available: bool,
    ) -> MenuItemResponse | None:
        reference = self._items.document(item_id)
        try:
            if not reference.get().exists:
                return None
            reference.update({"isAvailable": is_available})
            updated_document = reference.get()
            return (
                self._item_from_document(updated_document)
                if updated_document.exists
                else None
            )
        except NotFound:
            return None
        except GoogleAPICallError as error:
            raise RepositoryUnavailableError(
                "Could not update menu availability in Firestore."
            ) from error

    @staticmethod
    def _item_from_document(document) -> MenuItemResponse:
        data = document.to_dict() or {}
        return MenuItemResponse.model_validate({**data, "id": document.id})
