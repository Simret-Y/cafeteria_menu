# Milestone 2 — Cafeteria App (Data, Backend, and Tests)

## What is done and what is not

### Done
- **Local persistence (`shared_preferences`)**:
  - `CartLocalDataSource` + `CartStorageCodec` persist cart contents across app restarts in `cart_providers.dart`, with a dismissible storage-error banner on `CartScreen`.
  - `MenuCacheDataSource` + `MenuCacheCodec` cache the latest fetched menu catalog and timestamp, serving offline fallback data on network, timeout, or HTTP `5xx` errors (while keeping parse/`4xx` errors visible).
- **REST web service (FastAPI backend in `backend/`)**:
  - Full FastAPI service with endpoints under `/api/v1/menu` and `/api/v1/orders`, CORS configured for local dev, DTO validation, Firebase ID token verification, Firestore-backed repositories (`backend/app/repositories/`), and UTF-8 `backend/requirements.txt`.
  - Flutter clients (`MenuApiService`, `OrderApiService`, `ApiMenuRepository`, `ApiOrderRepository`) behind typed error mapping (`ApiException`, including HTTP `401`, `404`, `409`, `422`, `5xx`, network, and timeout).
  - Customer Home, Menu Details, and Checkout screens show loading, error/retry, empty, and offline-cache states.
- **Firebase Authentication & Cloud Firestore**:
  - Firebase Auth email/password login, registration, logout, and `authStateChanges()` session restoration wired via `auth_providers.dart` with mapped user-friendly error banners.
  - Firestore repositories: `FirestoreUserRepository` (`users/{uid}` profiles & role lookup), `FirestoreMenuRepository` (`menuItems/{itemId}` live stream & availability updates), and `FirestoreOrderRepository` (`orders/{orderId}` live stream, `saveCheckoutOrder`, status updates).
  - `OrderTrackingScreen` subscribes to `firestoreOrderByIdProvider` for live status synchronization when Firebase is initialized.
  - `CheckoutScreen` syncs confirmed HTTP `201` orders through `firestoreOrderRepositoryProvider` (guarded when `Firebase.apps.isEmpty`) and clears the cart only on HTTP `201`.
  - Updated `firestore.rules` enforcing customer-only self-signup role, user-scoped order reads, and staff/manager-only updates.
- **Wait-time calculation**: `WaitTimeCalculator` computes preparation wait time from cart/order items and is covered by unit tests.
- **Android setup**: `INTERNET` permission, `com.cafeteria.cafeteria_app` package match (`MainActivity.kt` + `android/app/google-services.json`), and debug-only cleartext HTTP `network_security_config.xml` for `127.0.0.1` and `10.0.2.2`.
- **Automated tests & coverage**:
  - Flutter: **166/166 passing** (`flutter analyze --fatal-infos` clean), **78.8%** line coverage without generated files (**78.7%** with generated files).
  - Backend: **33/33 passing** (18 subtests passed) via `pytest`.
- **First-pass release, privacy, and accessibility checklists**: Added [RELEASE.md](RELEASE.md), [PRIVACY.md](PRIVACY.md), and [ACCESSIBILITY.md](ACCESSIBILITY.md) based on the Week 14 starter templates.
- **Updated documentation**: Updated [README.md](README.md) (toolchain, Firebase, FastAPI `.env`, pytest, run commands, verification checklist) and [AI_USAGE.md](AI_USAGE.md).

### Data source & repository mapping (Milestone 2)

| User story | Feature | Data source(s) | Repository / data class |
|---|---|---|---|
| 1. Register / Login | Auth | Firebase Auth + Cloud Firestore | `AuthRepository`, `UserRepository` / `FirestoreUserRepository` |
| 2. Browse menu | Menu | FastAPI REST + `shared_preferences` cache + Cloud Firestore | `MenuRepository` / `ApiMenuRepository`, `MenuApiService`, `MenuCacheDataSource`, `FirestoreMenuRepository` |
| 3. Cart & Checkout | Cart / Orders | `shared_preferences` + FastAPI REST + Cloud Firestore | `CartRepository` / `CartLocalDataSource`, `OrderApiService`, `ApiOrderRepository`, `FirestoreOrderRepository` |
| 4. Track order & wait time | Orders | Cloud Firestore (real-time stream) + local fallback | `FirestoreOrderRepository` (`watchOrder`), `WaitTimeCalculator` |
| 5. Staff incoming orders & status | Staff | Cloud Firestore (real-time stream) | `FirestoreOrderRepository` (`watchAllOrders`, `updateStatus`) |
| 8. Manager availability view | Manager | Cloud Firestore | `FirestoreMenuRepository` (`watchAllItems`) |

### Not done / deferred to Final Submission (Week 14)
- Live camera-based QR-code pickup verification (Story 6) — placeholder UI only; `CAMERA` permission not yet declared.
- Google Gemini API personalized meal recommendations (Story 7) — placeholder UI only.
- Full Manager menu CRUD (add/edit/delete UI wired to backend/Firestore) and operational reports.
- Deploying the FastAPI backend to a production HTTPS host and configuring `development` / `production` flavors.
- Deploying and emulator-testing `firestore.rules`, plus live end-to-end verification with real Firebase Admin credentials.
- Release signing keystore, custom launcher icon, splash screen, dark theme, and manual TalkBack / VoiceOver / 200 % text-scale device audit.
- Note on Milestone 1 item: We completed the M1 promise to add `FirestoreOrderRepository` for real-time order status sync between Staff Dashboard and Customer Order Tracking.

---

## Pull requests authored and reviewed (Milestone 2)

- **Simret Yitbarek (`Simret-Y`)**
  - Authored: PR #7 (`milestone-2-backend` — FastAPI backend and Flutter API integration; integrated into `integration/milestone-2`).
  - Reviewed/merged: PR #10 (`feature/tinsae-clean-integration` -> `main`).
- **Meresiet Zekiros (`meresiet-zekiros`)**
  - Authored: PR #9 (`feature/api-integration` — Customer API integration, menu offline cache, cart persistence, checkout HTTP `201` handling, Firebase Auth session restoration, customer unit/widget tests, `README.md`, `AI_USAGE.md`; integrated into `integration/milestone-2`).
  - Audited: PR #10 and PR #11 diffs (documented in `AI_USAGE.md`).
- **Tinsae Aysheshim (`Tin21habesha`)**
  - Authored: PR #10 (`feature/tinsae-clean-integration` — merged to `main`), PR #11 (`integration/milestone-2` — combined M2 integration, Firestore repositories, live order tracking, hardened FastAPI Firestore backend & pytest suite, `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md`, `MILESTONE.md`, `README.md`).
- **Yared Gebre (`Yaya1200`)**
  - Staff & Manager Dashboard screens from M1/PR #8 were integrated with Firestore providers in PR #11. *(Note: No separate M2 pull request merged from Yared yet; QR scanner and Gemini recommendations are scheduled for Week 14.)*

*Note on PR process:* Before final submission, the team will ensure every member authors and reviews at least one merged PR with explicit GitHub review comments before merge.

---

## Self-score (Milestone 2 mini-rubric)

| Criterion | Points | Evidence |
|---|---|---|
| Local persistence correct across restarts | 2/2 | `CartLocalDataSource` and `MenuCacheDataSource` persist cart items and cached menu snapshots via `shared_preferences` and are wired into `cart_providers.dart` and `menu_providers.dart` with error banners and tests. |
| REST and Firebase sources each behind an interface; error and loading states handled | 2/2 | Both the FastAPI REST backend (`backend/`, 33 passing tests) and Firebase (Auth + Cloud Firestore) are accessed through repository/service interfaces with loading, error/retry, empty, and offline states handled in the UI. |
| Data-layer and flow tests passing | 2/2 | All 166 Flutter unit/widget/integration tests pass with 78.8% line coverage (excluding generated files), and all 33 backend pytest tests pass. |
| README setup steps work on a TA's machine | 1/1 | `README.md` documents the Flutter 3.47.7/Dart 3.13.5 toolchain, Firebase setup, `firestore.rules`, UTF-8 `backend/requirements.txt`, `.env.example`, backend startup/tests, and Flutter run commands. |
| Individual oral check (recorded per member) | -/3 | Assessed by the TA; not claimed in self-score. |
| **Total (self-assessed)** | **7/7** | (oral check excluded from self-score) |

---

## Analyzer, test, and coverage output (commit tagged `m2`)

Verification run on `Windows` with `Flutter 3.47.9` / `Dart 3.13.7` (note: `pubspec.yaml` specifies `sdk: ^3.13.0`, compatible with course toolchain `Flutter 3.47.7` / `Dart 3.13.5`) and `Python 3.13.17`:

```text
$ flutter analyze --fatal-infos
Analyzing cafeteria_app...
No issues found! (ran in 11.6s)

$ flutter test --coverage --reporter compact
00:36 +166: All tests passed!

Coverage (from coverage/lcov.info):
COVERAGE WITH GENERATED: 2089/2656 = 78.7%
COVERAGE WITHOUT GENERATED: 2089/2651 = 78.8%

$ cd backend && .\.venv\Scripts\python.exe -m pytest tests -v
============== 33 passed, 1 warning, 18 subtests passed in 1.43s ==============
```

---

## One thing we will change before the final submission

We will **deploy the FastAPI backend to an HTTPS production host, emulator-test and deploy `firestore.rules`, and complete the remaining device checks** (live Firebase end-to-end order tracking, physical-device QR scanning, Gemini recommendations, release signing, and TalkBack / 200 % text-scale accessibility verification).

---

## Milestone 1 Archive Summary (tag `m1`, commit `f829a3b`)

- All 11 proposed screens navigable via `go_router` with role-based bottom navigation.
- Feature-first architecture (`lib/features/<feature>/{domain,data,presentation}`) with Riverpod providers and Freezed models.
- 38–43 passing unit/widget tests at `m1` (in-memory repositories).
