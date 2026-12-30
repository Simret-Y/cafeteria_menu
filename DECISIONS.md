# Architectural Decisions

This document records the key architectural decisions implemented in the **Smart Integrated Cafeteria Menu and Order Management System** (Flutter, FastAPI, Firebase Authentication, Cloud Firestore, and Google Gemini).

---

## ADR-001: Separate FastAPI Backend and Cloud Firestore Responsibilities

### Context / Problem
The application needs two distinct kinds of backend behavior:
1. **Real-time shared state** so customers see live order status changes and staff/managers see incoming orders and menu availability immediately.
2. **Trusted server-side business logic** such as recomputing authoritative order totals/subtotals, enforcing status transitions, validating role permissions from server-side records, and calling third-party AI APIs with private credentials.

Putting all logic directly inside the Flutter client would expose business rules to tampering and make secret management impossible. Conversely, routing every real-time screen update through polling against FastAPI would add latency and unnecessary complexity.

### Decision Made
Use **Cloud Firestore as the application's primary data store and real-time synchronization layer**, while using **FastAPI (`/api/v1`) as the server-side API layer for validated business operations and AI recommendations**.

- **Firebase Authentication** handles user registration, sign-in, logout, and ID tokens.
- **Cloud Firestore** stores `users/{uid}`, `menuItems/{itemId}`, and `orders/{orderId}` and streams live updates to Flutter screens (`OrderTrackingScreen`, `StaffDashboardScreen`, and `ManagerDashboardScreen`).
- **FastAPI** reads and writes the same Firestore collections through the Firebase Admin SDK (`FirestoreMenuRepository` and `FirestoreOrderRepository`), verifies Firebase Bearer ID tokens (`check_revoked=True`), resolves roles from `users/{uid}`, validates menu availability and order pricing/transitions, and serves `POST /api/v1/recommendations`.

### Reasons
- **Integrity:** Order totals, unit prices, pickup tokens, and estimated wait times are calculated authoritatively on the server rather than trusted from client payloads.
- **Security:** `firestore.rules` protects direct client access, while FastAPI independently enforces authentication and role checks (`customer`, `staff`, `manager`) against Firestore `users/{uid}` rather than unverified client claims.
- **Real-time UX:** Firestore streams push order and availability updates to customers and staff without custom WebSocket infrastructure or polling loops.
- **Reuse without duplication:** Both Flutter and FastAPI share the same canonical Firestore collections (`users`, `menuItems`, `orders`).

### Consequences / Trade-offs
- **Dual client paths:** Flutter maintains both HTTP API services (`MenuApiService`, `OrderApiService`) and Firestore repositories (`FirestoreUserRepository`, `FirestoreMenuRepository`, `FirestoreOrderRepository`), which requires keeping schemas and field names synchronized (for example, `preparationTime` and order status mappings).
- **Operational setup:** Local development and CI require clear separation between real Firebase credentials and fake/mocked repositories.
- **Deployment requirement:** Production deployment must run FastAPI behind HTTPS (local development uses `http://127.0.0.1:8000/api/v1` and Android emulator `http://10.0.2.2:8000/api/v1`).

---

## ADR-002: Local Storage Strategy — `shared_preferences` Instead of Drift/SQLite

### Context / Problem
The Flutter application needs lightweight client-side persistence so that:
- A customer's active shopping cart survives app restarts before checkout.
- The most recently fetched menu catalog remains available as an offline fallback when the FastAPI backend is unreachable (network error, timeout, or HTTP `5xx`).

We evaluated whether to use a relational local database such as **Drift/SQLite** or key-value storage via **`shared_preferences`**.

### Decision Made
Use **`shared_preferences`** (`shared_preferences: ^2.5.6` in `pubspec.yaml`) with versioned JSON codecs for local persistence. **Drift/SQLite is not used in this project.**

Specifically, local storage is isolated behind two data sources:
- `lib/features/cart/data/datasources/cart_local_data_source.dart` with `CartStorageCodec` (persists active cart items and clears corrupt or unsupported payloads safely).
- `lib/features/menu/data/datasources/menu_cache_data_source.dart` with `MenuCacheCodec` (caches the latest menu snapshot and timestamp for offline fallback).

Authentication session persistence is handled by Firebase Authentication itself, not `shared_preferences`.

### Reasons
- **Simple data shape:** Only two small, non-relational blobs (a single cart list and a compact cafeteria menu snapshot) are persisted locally.
- **Source of truth lives remotely:** Multi-user order history, role records, and real-time updates already reside in Cloud Firestore, eliminating the need for a complex local relational schema.
- **Cross-platform simplicity:** `shared_preferences` avoids SQLite native setup, schema migration tooling, and extra code generation overhead across Android, iOS, web, and desktop targets.
- **Testability:** Unit and widget tests can inject mock `SharedPreferences` instances cleanly without spinning up database files.

### Consequences / Trade-offs
- **Limited query capability:** Key-value storage does not support relational joins, secondary indexes, or large-table pagination.
- **Whole-snapshot writes:** Updating one cart item or refreshing the menu re-serializes and writes the entire JSON string for that key.
- **Manual versioning:** Codec classes must explicitly handle schema versions and corrupt data recovery.
- **Future migration trigger:** If the app later needs rich offline-first order history, complex local filtering, or multi-step offline write queues, migrating those specific features to Drift/SQLite should be reconsidered.

---

## ADR-003: Server-Side Google Gemini Integration Through FastAPI

### Context / Problem
Customers need personalized meal recommendations (`POST /api/v1/recommendations`) based on preferred categories, maximum budget, and excluded ingredients. Calling the Google Gemini API directly from the Flutter app would require embedding or distributing the Gemini API key in client builds (APK/web bundle), making it extractable by any user, impossible to enforce centralized rate/budget limits, and unable to guarantee menu accuracy or privacy controls.

### Decision Made
Access the Google Gemini API **exclusively from the FastAPI backend** using the official `google-genai` Python SDK (`GEMINI_API_KEY` read only from server-side environment variables), exposed through the authenticated endpoint:

```text
POST /api/v1/recommendations
```

The endpoint follows these controls:
- **Authentication:** Reuses the existing Firebase Bearer token dependency (`Depends(get_current_user)`).
- **Data minimization:** Retrieves available items from the existing `MenuRepository` interface and sends **only** necessary menu metadata (`id`, `name`, `description`, `price`, `category`) and selected preferences (`preferredCategories`, `maxPrice`, `excludedIngredients`). Passwords, auth tokens, user IDs, emails, and phone numbers are never sent to Gemini or written to logs.
- **Pre-filtering:** Filters candidate items server-side for availability (`isAvailable == true`), `maxPrice`, `excludedIngredients`, and `preferredCategories` before calling Gemini. If the menu is empty or no items match, the endpoint returns `{"items": [], "source": "fallback"}` without making an external AI call.
- **Response validation:** Parses Gemini's JSON response strictly, removes any item whose `menuItemId` is not in the pre-filtered candidate allow-list (preventing hallucinated, unavailable, over-budget, wrong-category, or excluded items), deduplicates IDs, and bounds reason length and item count.
- **Graceful fallback:** When `GEMINI_API_KEY` is missing, the Gemini request times out or fails, or the response is malformed/empty/fully invalid, the service falls back to deterministic server-side ranking (`source: "fallback"`) using the already-filtered candidates.

### Reasons
- **API key security:** The Gemini API key stays on the server and is never shipped to Flutter clients or committed to Git (`backend/.env` is gitignored; `backend/.env.example` contains an empty placeholder).
- **Hallucination prevention:** Validating returned `menuItemId` values against the live candidate allow-list guarantees that clients only receive real, currently available items matching active constraints.
- **Reliability and testability:** The app remains functional during AI outages, quota limits, missing credentials, and CI runs (where no live API key is needed).
- **Key rotation and model control:** Prompts, timeouts, models (`GEMINI_MODEL`), and API keys can be updated on the backend without rebuilding or redeploying the mobile app.

### Consequences / Trade-offs
- **Extra network hop & latency:** Recommendation requests travel Flutter → FastAPI → Firestore → Gemini → FastAPI → Flutter instead of a single client call.
- **Backend availability dependency:** Personalized AI recommendations require the FastAPI server to be reachable; when offline, Flutter can still browse cached menu items via `MenuCacheDataSource`.
- **Current menu schema constraint:** The existing `MenuItemResponse` schema and Firestore `menuItems` documents do not yet contain a structured `ingredients` list, so `excludedIngredients` filtering currently inspects `name`, `description`, and `category` with word-boundary matching. Adding a structured `ingredients`/`allergens` field in Firestore would make allergen exclusion stronger in a future iteration.
- **Operational cost management:** Because the backend holds the shared API key, production deployment should pair `get_current_user` authentication with request rate limiting and Gemini quota alerts.
