from fastapi import HTTPException, status

from app.core.firebase import FirebaseUnavailableError, get_firestore_client
from app.repositories.menu_repository import FirestoreMenuRepository
from app.repositories.order_repository import FirestoreOrderRepository


def _unavailable() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        detail="The data service is temporarily unavailable.",
    )


def get_menu_repository() -> FirestoreMenuRepository:
    try:
        return FirestoreMenuRepository(get_firestore_client())
    except FirebaseUnavailableError as error:
        raise _unavailable() from error


def get_order_repository() -> FirestoreOrderRepository:
    try:
        return FirestoreOrderRepository(get_firestore_client())
    except FirebaseUnavailableError as error:
        raise _unavailable() from error
