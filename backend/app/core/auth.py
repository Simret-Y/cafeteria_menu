from dataclasses import dataclass
from typing import Literal, TypeGuard

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from firebase_admin import auth
from firebase_admin.exceptions import FirebaseError
from google.api_core.exceptions import GoogleAPICallError

from app.core.firebase import (
    FirebaseUnavailableError,
    get_firebase_app,
    get_firestore_client,
)

UserRole = Literal["customer", "staff", "manager"]
_VALID_ROLES = frozenset({"customer", "staff", "manager"})
_bearer_scheme = HTTPBearer(auto_error=False)


@dataclass(frozen=True)
class CurrentUser:
    uid: str
    role: UserRole


def _is_user_role(value: object) -> TypeGuard[UserRole]:
    return isinstance(value, str) and value in _VALID_ROLES


def _unauthorized() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="A valid Firebase Bearer token is required.",
        headers={"WWW-Authenticate": "Bearer"},
    )


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer_scheme),
) -> CurrentUser:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise _unauthorized()

    try:
        decoded_token = auth.verify_id_token(
            credentials.credentials,
            app=get_firebase_app(),
            check_revoked=True,
        )
    except (
        auth.InvalidIdTokenError,
        auth.ExpiredIdTokenError,
        auth.RevokedIdTokenError,
        auth.UserDisabledError,
        ValueError,
    ) as error:
        raise _unauthorized() from error
    except (FirebaseUnavailableError, FirebaseError, GoogleAPICallError) as error:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Firebase authentication is temporarily unavailable.",
        ) from error

    uid = decoded_token.get("uid")
    if not isinstance(uid, str) or not uid:
        raise _unauthorized()

    try:
        profile = (
            get_firestore_client()
            .collection("users")
            .document(uid)
            .get()
        )
    except (FirebaseUnavailableError, FirebaseError, GoogleAPICallError) as error:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="The user profile service is temporarily unavailable.",
        ) from error

    profile_data = profile.to_dict() if profile.exists else None
    role = profile_data.get("role") if profile_data is not None else None
    if not _is_user_role(role):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="The account does not have a valid assigned role.",
        )

    return CurrentUser(uid=uid, role=role)


def require_roles(*allowed_roles: UserRole):
    def dependency(
        user: CurrentUser = Depends(get_current_user),
    ) -> CurrentUser:
        if user.role not in allowed_roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You are not authorized to perform this action.",
            )
        return user

    return dependency
