# AI Usage — Cafeteria App — Milestone 1

This file documents how each member used AI tools during Milestone 1.

---

## Member 1 — Simret Yitbarek

**AI tools used:** GitHub Copilot, ChatGPT

**What I used AI for:**
- Generating the initial `pubspec.yaml` dependency list for `flutter_riverpod`,
  `go_router`, and `freezed`.
- Drafting the go_router configuration (`app_router.dart`) and getting an example
  of a redirect guard based on auth state.
- Getting an explanation of `ProviderScope` placement in `main.dart`.

**What I did not use AI for:**
- Deciding the feature-first folder structure — this came from the instructor's requirement.
- Writing the `AppBottomNav` role-switching logic — written and debugged manually.
- Reviewing and merging teammates' pull requests.

**How I verified AI output:**
- Ran `flutter analyze` and `flutter test` after every AI-assisted edit to confirm
  there were no issues before committing.

---

## Member 2 — Meresiet Zekiros

**AI tools used:** GitHub Copilot, ChatGPT

**What I used AI for:**
- Scaffolding the `LoginScreen` and `RegisterScreen` form widgets with `TextFormField`
  and `GlobalKey<FormState>`.
- Getting examples of `SegmentedButton` usage for the role selector in the login form.
- Asking how to structure a `Notifier<T>` with derived state (for `CartState`).
- Generating placeholder stubs for teammate screens so the app could build end-to-end.

**What I did not use AI for:**
- Form validation logic in `FormValidators` — written from scratch.
- The `CustomerHomeScreen` category filter and search bar logic.
- Writing widget tests — test cases written manually; AI only consulted for
  `WidgetTester` API signatures.

**How I verified AI output:**
- Reviewed every generated snippet line by line before committing.
- All 20 widget and unit tests pass without modification from AI output.

---

## Member 3 — Tinsae Aysheshim

**AI tools used:** Antigravity (Google DeepMind), GitHub Copilot

**What I used AI for:**
- Generating the Freezed `Order` model and `OrderStatus` enum boilerplate.
- Asking for the correct `Notifier<List<Order>>` pattern in Riverpod 3.x.
- Scaffolding the `OrderTrackingScreen` layout (stepper, cards) — colours, animation,
  and QR `CustomPainter` logic customised manually afterwards.

**What I did not use AI for:**
- Designing the state flow between `CartNotifier` and `OrderNotifier`
  (`trackFromCheckout` via `addPostFrameCallback`) — reasoned through manually.
- Writing the 18 unit test cases — each assertion written from the specification.

**How I verified AI output:**
- `flutter analyze --fatal-infos`: No issues found.
- `flutter test test/order_tracking_test.dart`: 18/18 passed.
- Reviewed all generated code for correctness before committing.

---

## Member 4 — Yared Gebre

**AI tools used:** ChatGPT

**What I used AI for:**
- Getting starter code for the `StaffDashboardScreen`, `ManagerDashboardScreen`,
  `QrScannerScreen`, and `RecommendationsScreen` placeholder widgets.
- Asking how to use the shared `PlaceholderScreen` widget consistently across stubs.

**What I did not use AI for:**
- Deciding which screens are stubs vs. fully implemented — determined by the
  instructor's milestone guidance.
- Reviewing PR #4 (Tinsae's order tracking).

**How I verified AI output:**
- Confirmed all stub screens compile and are reachable via go_router by running
  `flutter test test/navigation_test.dart`.

---

# AI Usage — Cafeteria App — Milestone 2

## Member 2 — Meresiet Zekiros (Customer Experience & Persistence)

**AI tools used:** Antigravity (Google DeepMind)

**AI-use level:** Moderate — AI assisted with implementation, refactoring, test scaffolding, read-only branch/PR audits, and documentation drafting. Scope, contracts, branch safety, and review decisions were directed and reviewed by Meresiet.

**AI-assisted work:**
- **API preparation & error handling:** Drafting FastAPI `http` client services, DTOs, `ApiConfig`, `ApiException` (including HTTP `409`), and debug-only Android cleartext `network_security_config.xml`.
- **Menu integration & offline caching:** Connecting `MenuApiService` and `MenuCacheDataSource` (`shared_preferences`) into `menu_providers.dart`, `CustomerHomeScreen`, and `MenuDetailsScreen` with loading, error/retry, empty, pull-to-refresh, and offline cache fallback (network, timeout, and `5xx` only).
- **Cart persistence & checkout:** Integrating `CartLocalDataSource` and `CartStorageCodec` into `cart_providers.dart`, adding persistence failure UI banner on `CartScreen`, connecting `CheckoutScreen` to `OrderApiService` with injectable Firebase Bearer token callback, duplicate-submit guard, and cart preservation on failure.
- **Firebase Auth & session restoration:** Integrating Firebase login, registration, logout, Firestore user profile/role resolution, error mapping, `MainActivity.kt` package fix, Android `INTERNET` permission, and `authStateChanges()` session restoration.
- **Automated tests & documentation:** Scaffolding unit/widget tests across menu, cart, checkout, and auth flows; auditing PR #10 and PR #11; drafting customer setup instructions in `README.md`.

**Files created/modified (customer scope):**
- `lib/core/network/{api_config,api_exception}.dart`, `lib/core/widgets/async_state_views.dart`
- `lib/features/menu/data/{datasources/menu_api_service,datasources/menu_cache_codec,datasources/menu_cache_data_source,dtos/menu_item_dto}.dart`, `lib/features/menu/presentation/{providers/menu_providers,screens/customer_home_screen,screens/menu_details_screen,widgets/meal_visual}.dart`
- `lib/features/cart/data/{datasources/cart_local_data_source,datasources/cart_storage_codec,mappers/checkout_order_request_mapper}.dart`, `lib/features/cart/presentation/{providers/cart_providers,screens/cart_screen,screens/checkout_screen}.dart`
- `lib/features/orders/data/{datasources/order_api_service,dtos/create_order_request_dto,dtos/order_response_dto}.dart`, `lib/features/orders/presentation/providers/order_api_providers.dart`
- `lib/features/auth/presentation/{providers/auth_providers,providers/auth_ui_state_providers,screens/login_screen,screens/register_screen,utils/auth_error_mapper,utils/user_role_mapper,widgets/auth_error_banner}.dart`
- `android/app/src/debug/{AndroidManifest.xml,res/xml/network_security_config.xml}`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/kotlin/com/cafeteria/cafeteria_app/MainActivity.kt`
- Tests under `test/core/`, `test/features/auth/`, `test/features/cart/`, `test/features/menu/`, `test/features/orders/`, `test/helpers/test_app.dart`
- `README.md`, `AI_USAGE.md`

**Manual verification performed & verification tools used:**
- Reviewed diffs and PR comparisons manually (`git status`, `git diff`, `gh pr view`).
- Fixed the Checkout → Track Order handoff (`cart_providers.dart`, `checkout_screen.dart`, `checkout_integration_test.dart`) with pre-`await` notifier capture so the confirmed HTTP `201` API order displays immediately on `OrderTrackingScreen`.
- Ran `flutter pub get`, `flutter analyze --fatal-infos` (`No issues found!`), and `flutter test --reporter expanded` on Flutter `3.47.7` / Dart `3.13.5` (**165/165 tests passed** on `integration/milestone-2`, all using mocks/fakes).
- **Not yet verified live:** Live Firebase Console Auth/Firestore checks, live FastAPI end-to-end checks (no Python/venv configured locally and `GOOGLE_APPLICATION_CREDENTIALS` unset), real app-restart cart persistence, and `flutter build apk --debug` (Android `cmdline-tools` missing and licenses unaccepted per `flutter doctor`).

---

## Member 3 — Tinsae Aysheshim (Firebase Auth, Firestore Data Layer & Milestone 2 Integration)

**AI tools used:** Antigravity (Google DeepMind)

**AI-use level:** Moderate — AI assisted with Firestore repository mapping, FastAPI backend Firestore/auth alignment, security rules review, test scaffolding, Milestone 2 checklist drafting, and final verification/documentation. Architecture decisions, security rules, and final review were directed by Tinsae.

**AI-assisted work:**
- **Firebase & Firestore data layer:** `FirestoreUserRepository`, `FirestoreMenuRepository`, `FirestoreOrderRepository` (including `checkoutOrderData` / `saveCheckoutOrder` and live order stream `firestoreOrderByIdProvider`), `WaitTimeCalculator`, and updated `firestore.rules`.
- **FastAPI backend hardening:** Repository contracts (`backend/app/repositories/contracts.py`), Firebase Admin initialization (`backend/app/core/firebase.py`), dependency injection (`backend/app/core/dependencies.py`), bearer-token auth + Firestore role enforcement (`backend/app/core/auth.py`), Firestore-backed menu/order repositories, updated schemas/routes/service, UTF-8 `backend/requirements.txt`, and backend test suite (`backend/tests/`).
- **Integration & safety fix:** Guarding `CheckoutScreen` Firestore sync behind `Firebase.apps.isEmpty` via `firestoreOrderRepositoryProvider` instead of instantiating `FirestoreOrderRepository()` directly.
- **Milestone 2 documentation & checklists:** First-pass `RELEASE.md`, `PRIVACY.md`, and `ACCESSIBILITY.md` based on the Week 14 starter templates; updated `README.md`, `MILESTONE.md`, and `AI_USAGE.md`.

**Files created/modified:**
- `firestore.rules`, `firebase.json`, `lib/firebase_options.dart`
- `lib/features/auth/{domain/app_user,domain/auth_error_mapper,domain/auth_repository,domain/user_role_mapper,domain/repositories/user_repository,data/repositories/firestore_user_repository}.dart`
- `lib/features/menu/data/repositories/firestore_menu_repository.dart`
- `lib/features/orders/{domain/wait_time_calculator,data/repositories/firestore_order_repository,presentation/providers/order_providers,presentation/screens/order_tracking_screen}.dart`
- `lib/features/cart/presentation/screens/checkout_screen.dart`
- `backend/{.env.example,.gitignore,requirements.txt}`, `backend/app/...`, `backend/tests/{test_api_updates,test_auth_and_authorization,test_firestore_repositories}.py`
- `test/tinsae_firestore_data_test.dart`
- `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md`, `README.md`, `MILESTONE.md`, `AI_USAGE.md`

**Manual verification performed:**
- `flutter analyze --fatal-infos` — No issues found.
- `flutter test --coverage` — 166/166 tests passed (coverage summary recorded in `MILESTONE.md`).
- `backend\.venv\Scripts\python.exe -m pytest tests -v` (from `backend/`) — 33/33 tests passed (18 subtests passed).
- **Not yet verified live:** Live Firebase Console rule deployment, live backend with service-account credentials, physical device TalkBack/VoiceOver audit, and Android release signing.

---

## Member 1 — Simret Yitbarek (FastAPI Backend & Core Integration)

**AI tools used:** GitHub Copilot / ChatGPT (self-reported in PR #7 / branch `milestone-2-backend`)

**AI-use level:** Light–moderate — initial FastAPI backend scaffolding, API route structure, and Flutter API client (`lib/core/network/api_client.dart`, `ApiMenuRepository`, `ApiOrderRepository`).

**Files created/modified:**
- `backend/app/main.py`, `backend/app/api/routes/{menu,orders}.py`, `backend/app/core/auth.py`, `backend/app/repositories/{menu_repository,order_repository}.py`, `backend/app/schemas/{menu,menu_update,order}.py`, `backend/app/services/order_service.py`
- `lib/core/network/{api_client,api_client_provider}.dart`, `lib/features/menu/data/repositories/api_menu_repository.dart`, `lib/features/cart/data/repositories/api_order_repository.dart`
- `test/{api_menu_repository_test,api_order_repository_test,cart_order_submission_test}.dart`

**Verification performed:**
- Covered by `flutter test` and `backend` `pytest` suites. *(Note: Simret should expand her verification notes here if additional tools were used.)*

---

## Member 4 — Yared Gebre (Staff & Manager Dashboards)

**AI tools used:** GitHub Copilot / Copilot SDK

**AI-use level:** Moderate — used to repair PR #8 integration defects, reconcile staff/manager code with the Milestone 2 architecture, add lifecycle validation, and produce repository-stream tests.

**AI-assisted work:**
- Repaired undefined M2 provider and authentication APIs for Staff/Manager integration.
- Connected the Staff dashboard to the shared Firestore order repository and customer order stream.
- Connected manager availability writes to the shared menu repository abstraction.
- Added domain, Firestore, and FastAPI order transition validation.
- Added guarded QR pickup completion for `ready` orders only.
- Repaired stale staff/order tests and added fake-repository behavior tests.

**Files primarily modified for this repair:**
- `lib/features/staff/presentation/providers/staff_providers.dart`
- `lib/features/staff/presentation/screens/staff_dashboard_screen.dart`
- `lib/features/manager/presentation/screens/manager_dashboard_screen.dart`
- `lib/features/orders/domain/entities/order_status.dart`
- `lib/features/orders/data/repositories/firestore_order_repository.dart`
- `lib/features/orders/data/repositories/in_memory_order_repository.dart`
- `lib/features/orders/presentation/providers/order_providers.dart`
- `lib/features/menu/presentation/providers/menu_providers.dart`
- `lib/features/menu/data/repositories/firestore_menu_repository.dart`
- `lib/features/menu/domain/repositories/menu_repository.dart`
- `lib/features/auth/presentation/providers/auth_providers.dart`
- `lib/features/auth/presentation/screens/login_screen.dart`
- `lib/features/auth/presentation/screens/register_screen.dart`
- `lib/features/cart/presentation/providers/cart_providers.dart`
- `lib/features/qr_scanner/presentation/screens/qr_scanner_screen.dart`
- `backend/app/services/order_service.py`
- `backend/tests/test_api_updates.py`
- `test/staff_test.dart`, `test/order_tracking_test.dart`

**Verification performed:**
- `flutter analyze --fatal-infos` — No issues found.
- Targeted Staff/Order tests — passed.
- Backend `python -m pytest -q tests` — 34 tests and 16 subtests passed.
- Firestore emulator rules — 10/10 tests passed.
- Full Flutter `flutter test --coverage` — 148/148 tests passed; LCOV line coverage 73.64%.

All lifecycle and architecture decisions were reviewed and adjusted against the actual repository code; generated UI and test suggestions were not accepted without running the analyzer and tests.

---

# AI Usage — Final Submission (Week 14)

## Member 3 — Tinsae Aysheshim (Final Submission Integration, Tests, Flavours & Auth Fixes)

**AI tools used:** Antigravity (Google DeepMind)

**AI-use level:** Moderate — assisted with repository failure-path test doubles, integration test scaffolding, Android flavour/signing/icon/splash setup, auth bug diagnosis/fixes, and final documentation assembly.

**Files created/modified:**
- `test/firebase_repositories_test.dart`, `integration_test/app_flow_test.dart`, `test/tinsae_firestore_data_test.dart`
- `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/{development,production}/google-services.json`, `android/key.properties.example`, launcher icons & splash screen resources
- `lib/main.dart`, `lib/features/auth/domain/app_user.dart`, `lib/features/auth/presentation/providers/auth_providers.dart`, `lib/features/auth/presentation/screens/{login_screen,register_screen}.dart`
- `pubspec.yaml`, `pubspec.lock`, `RELEASE.md`, `README.md`, `USER_TEST.md`, `MILESTONE.md`, `AI_USAGE.md`

**Errors found & fixed during AI review:**
- `android/app/src/main/AndroidManifest.xml` was missing `android.permission.INTERNET` after PR #8/#12 (breaks release builds); restored alongside `CAMERA`.
- `AppUser.toFirestore()` wrote `name` without `createdAt`, which `firestore.rules` rejects (`hasOnly(['displayName', 'email', 'role', 'createdAt', 'updatedAt'])`); aligned schema and added `_isManualAuthInProgress` guard to prevent `authStateChanges()` signing out newly registered users before `saveUser()` finishes.
- `test/firebase_repositories_test.dart` initial draft used field name `collection` (conflicting with `DocumentReference.collection(...)`) and `Map<String, dynamic>` in `Transaction.update` (mismatching `Map<Object, Object?>`); fixed both and added `// ignore_for_file: subtype_of_sealed_class, must_be_immutable`.
- `integration_test/app_flow_test.dart` had an ambiguous `orderRepositoryProvider` import (`cart_providers.dart` vs `order_providers.dart`); fixed with `hide orderRepositoryProvider`.

**Manual verification performed:**
- `flutter analyze --no-pub --fatal-infos` — No issues found.
- `flutter test --no-pub --coverage` — passed (exact final count & coverage recorded in `MILESTONE.md`).
- `backend\.venv\Scripts\python.exe -m pytest tests -q` — 51 passed, 32 subtests passed.
