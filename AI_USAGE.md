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
