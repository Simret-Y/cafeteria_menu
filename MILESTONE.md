# Final Submission — Smart Integrated Cafeteria Menu (Tag `final`)

## What is done and what is not

### Done
- **All core & "should" features wired end-to-end:**
  - **Authentication & roles:** Firebase Email/Password auth (`login`, `register`, `logout`, `authStateChanges()` session restoration) with Firestore role lookup (`users/{uid}`), `AppUser.toFirestore()` aligned with `firestore.rules` (`displayName`, `email`, `role`, `createdAt`, `updatedAt`), `_isManualAuthInProgress` race guard, and surfaced `AuthErrorMapper` messages via `AuthErrorBanner`.
  - **Local persistence (`shared_preferences`):** `CartLocalDataSource` + `CartStorageCodec` (cart survives restarts, dismissible error banner) and `MenuCacheDataSource` + `MenuCacheCodec` (offline menu fallback on network/timeout/`5xx`).
  - **REST backend (`backend/` — FastAPI):** Endpoints for `/api/v1/menu`, `/api/v1/orders`, and `/api/v1/recommendations` (Google Gemini proxy via server-side `GEMINI_API_KEY` with graceful fallback; excludes passwords/tokens/phone), Firebase ID token auth, Firestore-backed repositories, UTF-8 `requirements.txt`, and `.env.example`.
  - **Firebase / Cloud Firestore:** `FirestoreUserRepository`, `FirestoreMenuRepository`, `FirestoreOrderRepository` (live order streams + transactional status validation), and `firestore.rules` tested via `npm run test:firestore-rules` (**10/10 emulator rules tests**).
  - **Device feature (QR Scanner):** `mobile_scanner`-based `QrScannerScreen` with `CAMERA` permission, lifecycle/error handling, and guarded pickup completion for `ready` orders only.
  - **AI feature (Recommendations):** `RecommendationRepository` interface (`ApiRecommendationRepository` + local fallback), Riverpod providers, consent/disclosure UX, and `AI_FEATURE.md`.
  - **UI polish & accessibility:** Customer responsive layouts and semantic labels/tooltips across auth, menu, cart, checkout, and order tracking (`ACCESSIBILITY.md`), plus `presentation/presentation_outline.md`.
  - **Android flavours, icon, splash & signing:**
    - `development` (`com.cafeteria.cafeteria_app.dev`, `Smart Cafeteria Dev`, `-dev`, `--dart-define=USE_FIREBASE_EMULATOR=true` support) and `production` (`com.cafeteria.cafeteria_app`, `Smart Cafeteria`).
    - Restored `android.permission.INTERNET` alongside `CAMERA` in `android/app/src/main/AndroidManifest.xml`.
    - Branded launcher icons (`mdpi`–`xxxhdpi`), adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml`), and native splash screen (`#2E7D32`).
    - Release signing wired to untracked `android/key.properties` (template: `android/key.properties.example`; zero secrets committed).
  - **Tests & CI:**
    - GitHub Actions workflow `.github/workflows/ci.yml` (`flutter analyze --fatal-infos`, `flutter test --coverage`, and backend `pytest`).
    - `test/firebase_repositories_test.dart` (29 failure-path & CRUD tests for `FirestoreUserRepository`, `FirestoreMenuRepository`, `FirestoreOrderRepository`, `FirebaseAuthRepository`).
    - `integration_test/app_flow_test.dart` covering login → menu search → cart → checkout HTTP `201` → order tracking, checkout HTTP `500` failure path, and staff status update.
    - All **177/177 Flutter tests** passing (**70.8%** line coverage without generated files; **70.7%** with generated).
    - All **51/51 backend `pytest` tests** passing (**32 subtests**).
- **Documents present:** `README.md`, `MILESTONE.md`, `AI_USAGE.md`, `AI_FEATURE.md`, `DECISIONS.md`, `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md`, `USER_TEST.md`, `presentation/presentation_outline.md`.

### Known limitations / follow-ups
- Structured `ingredients` field is not yet in `MenuItem`; excluded-ingredient filtering searches `name`, `description`, and `category` (documented in `DECISIONS.md` and `AI_FEATURE.md`).
- Signed production `.apk`/`.aab` build, GitHub Release attachment, production HTTPS backend URL deployment, and live emulator run of `integration_test/app_flow_test.dart` require local keystore/service-account credentials outside git.
- Screenshots in `README.md` and additional external participant notes in `USER_TEST.md` can be appended before the live presentation (Mon 4 / Tue 5 Jan 2027).
- `Continue as Customer` uses `customer@cafeteria.local` / `password123`, which must exist in Firebase Auth Console when using live Firebase.

---

## Pull requests authored and reviewed (across M1, M2, and Final)

- **Simret Yitbarek (`Simret-Y`)**
  - Authored: PR #1, PR #2 (M1), PR #7 (`milestone-2-backend`, backend integrated in PR #11), **PR #13** (`feature/simret-ai-backend-ci` — Gemini AI backend, CI pipeline, `DECISIONS.md`, **merged**).
  - Reviewed/merged: PR #10, PR #11, **PR #15**.
- **Meresiet Zekiros (`meresiet-zekiros`)**
  - Authored: PR #3 (M1), PR #9 (`feature/api-integration`, **merged**), and branch `feature/meresiet-ui-accessibility-docs` (`d309b41` — UI polish, accessibility labels, `ACCESSIBILITY.md`, `presentation/presentation_outline.md`, **merged into `main` for `final`**).
  - Reviewed: PR #11 (changes requested + approved).
- **Tinsae Aysheshim (`Tin21habesha`)**
  - Authored: PR #4, PR #5, PR #6 (M1), PR #10, PR #11 (M2), **PR #15** (`feat/tests-flavors-release` — repo failure tests, integration tests, Android flavours, icon/splash, signing config, `INTERNET` fix, auth fixes, **merged**), plus final merge & `final` tag.
  - Reviewed/commented: PR #7, PR #8, and merged `feature/meresiet-ui-accessibility-docs`.
- **Yared Gebre (`Yaya1200`)**
  - Authored: PR #8 & PR #12 (staff/manager live workflows, Firestore rules tests, **merged**), **PR #14** (`feature/staff-manager-prototype` — QR scanner lifecycle/error handling, AI recommendation interface/providers/UI, `AI_FEATURE.md`, `PRIVACY.md`, **merged**).

---

## Self-score summary (Final Submission)

| Area | Evidence (1 sentence) |
|---|---|
| Core app, architecture & navigation | All customer, staff, and manager screens run on `go_router`, Riverpod, Freezed, and feature-first folders with loading, error, and empty states. |
| Data sources (local, REST, Firebase) | `shared_preferences`, FastAPI (`backend/`), Firebase Auth, and Cloud Firestore are all behind repository interfaces and wired into the running app. |
| Device & AI features | `QrScannerScreen` handles camera lifecycle and ready-only pickup verification, and AI recommendations sit behind `RecommendationRepository` with consent, disclosure, fallback, and `AI_FEATURE.md`. |
| Tests, rules & CI | 177/177 Flutter tests pass (70.8% coverage excl. generated), 51/51 backend `pytest` tests pass, `firestore.rules` has 10/10 emulator tests, `integration_test/app_flow_test.dart` covers main stories, and `.github/workflows/ci.yml` runs analyze and tests. |
| Release, flavours & docs | Android `development`/`production` flavours, `INTERNET` permission fix, branded icon/splash, gitignored signing config, and all required markdown docs (`README.md`, `MILESTONE.md`, `AI_USAGE.md`, `AI_FEATURE.md`, `DECISIONS.md`, `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md`, `USER_TEST.md`) are in place. |
| Individual oral check | Assessed after final submission via online questions; not claimed here. |

---

## Analyzer, test, and coverage output (commit tagged `final`)

Verified locally on Windows (`Flutter 3.47.9` / `Dart 3.13.7`, `pubspec.yaml` constraint `sdk: ^3.13.0`, compatible with course toolchain `Flutter 3.47.7` / `Dart 3.13.5`) and `Python 3.13.17`:

```text
$ flutter analyze --no-pub --fatal-infos
Analyzing cafeteria_app...
No issues found! (ran in 9.1s)

$ flutter test --no-pub --coverage --reporter compact
00:42 +177: All tests passed!

Coverage (from coverage/lcov.info):
WITH GENERATED:    2399/3395 = 70.7%
WITHOUT GENERATED: 2399/3390 = 70.8%

$ cd backend && .\.venv\Scripts\python.exe -m pytest tests -q
51 passed, 1 warning, 32 subtests passed in 8.13s
```

Previous tags (`proposal` → `b025410`, `m1` → `f829a3b`, `m2` → `c0d5f70`) remain untouched.
