import os
from pathlib import Path
from threading import Lock

import firebase_admin
from firebase_admin import credentials, firestore
from google.api_core.exceptions import GoogleAPICallError
from google.auth.exceptions import DefaultCredentialsError
from firebase_admin.exceptions import FirebaseError


class FirebaseUnavailableError(RuntimeError):
    """Firebase Admin or Firestore could not be initialized."""


_BACKEND_DIR = Path(__file__).resolve().parents[2]
_lock = Lock()
_dotenv_loaded = False


def ensure_env_loaded() -> None:
    """Load backend/.env once without overriding existing environment variables."""
    global _dotenv_loaded

    with _lock:
        if not _dotenv_loaded:
            from dotenv import load_dotenv

            load_dotenv(_BACKEND_DIR / ".env")
            _dotenv_loaded = True


def get_firebase_app() -> firebase_admin.App:
    ensure_env_loaded()

    with _lock:
        try:
            return firebase_admin.get_app()
        except ValueError:
            options = {}
            project_id = os.getenv("FIREBASE_PROJECT_ID")
            if project_id:
                options["projectId"] = project_id

            try:
                return firebase_admin.initialize_app(
                    credentials.ApplicationDefault(),
                    options=options,
                )
            except (
                DefaultCredentialsError,
                FirebaseError,
                GoogleAPICallError,
                ValueError,
            ) as error:
                raise FirebaseUnavailableError(
                    "Firebase Admin credentials are unavailable or invalid."
                ) from error


def get_firestore_client():
    try:
        return firestore.client(app=get_firebase_app())
    except (
        FirebaseError,
        GoogleAPICallError,
        DefaultCredentialsError,
        ValueError,
    ) as error:
        raise FirebaseUnavailableError(
            "Firestore is unavailable or has not been configured."
        ) from error
