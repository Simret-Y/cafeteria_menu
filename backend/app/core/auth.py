from typing import Callable, Literal

from fastapi import Depends, HTTPException, Request, status
import firebase_admin
from firebase_admin import auth as firebase_auth
from firebase_admin import credentials, firestore


Role = Literal["customer", "staff", "manager"]


def initialize_firebase() -> firebase_admin.App:
    if firebase_admin._apps:
        return firebase_admin.get_app()

    credentials_path = __import__("os").environ.get("GOOGLE_APPLICATION_CREDENTIALS")
    if credentials_path:
        app_credentials = credentials.ApplicationDefault()
    else:
        app_credentials = credentials.ApplicationDefault()

    return firebase_admin.initialize_app(app_credentials)


def verify_firebase_token(request: Request) -> dict:
    authorization = request.headers.get("Authorization")
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="A Firebase bearer token is required",
        )

    token = authorization.removeprefix("Bearer ").strip()
    if not token:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="A Firebase bearer token is required",
        )

    initialize_firebase()
    try:
        decoded = firebase_auth.verify_id_token(token)
    except firebase_auth.InvalidIdTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid Firebase ID token",
        )
    except firebase_auth.ExpiredIdTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Expired Firebase ID token",
        )
    except firebase_auth.RevokedIdTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Revoked Firebase ID token",
        )

    uid = decoded.get("uid")
    if not uid:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Firebase ID token has no uid",
        )
    return decoded


def get_authoritative_role(decoded_token: dict = Depends(verify_firebase_token)) -> Role:
    uid = decoded_token["uid"]
    initialize_firebase()
    db = firestore.client()
    profile = db.collection("users").document(uid).get()
    if not profile.exists:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No user profile exists",
        )

    role = profile.to_dict().get("role")
    if role not in ("customer", "staff", "manager"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid or missing user role",
        )
    return role


def require_roles(*allowed_roles: Role) -> Callable:
    def dependency(
        decoded_token: dict = Depends(verify_firebase_token),
        role: Role = Depends(get_authoritative_role),
    ) -> dict:
        if role not in allowed_roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Insufficient permissions",
            )
        return decoded_token

    return dependency


require_customer = require_roles("customer")
require_staff = require_roles("staff", "manager")
require_manager = require_roles("manager")
