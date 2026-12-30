# Release Checklist — Smart Integrated Cafeteria Menu

Updated for **Final Submission** (30 December 2026). Checked items (`[x]`) are verified in code or automated tests; unchecked items (`[ ]`) must be completed locally/on-device before tagging `final` or publishing the GitHub Release.

## Identity
- [x] Application IDs configured in `android/app/build.gradle.kts`: `com.cafeteria.cafeteria_app` (`production`) and `com.cafeteria.cafeteria_app.dev` (`development`).
- [x] Flavour-specific app names configured via `@string/app_name` (`Smart Cafeteria` for production, `Smart Cafeteria Dev` for development).
- [x] Version and build number configured in `pubspec.yaml` (`1.0.0+1`, dev builds append `-dev`).
- [x] Custom branded launcher icons generated for `mdpi`–`xxxhdpi` plus adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml` and `ic_launcher_foreground.png`).
- [x] Custom native splash screen configured in `drawable/launch_background.xml` and `drawable-v21/launch_background.xml` using brand color `#2E7D32` and `launch_logo.png`.

## Configuration
- [x] Two Android flavours configured (`development` and `production`) with separate `google-services.json` files (`android/app/src/development/` and `android/app/src/production/`).
- [x] `development` flavour supports Firebase emulators via `--dart-define=USE_FIREBASE_EMULATOR=true` (Auth `9099`, Firestore `8080`, auto-switches `10.0.2.2` on Android / `127.0.0.1` elsewhere).
- [ ] Register the `com.cafeteria.cafeteria_app.dev` Android app in Firebase Console if running the `development` flavour against live Firebase (not needed when using emulators).
- [ ] Deploy the FastAPI backend to a production HTTPS endpoint and pass `--dart-define=API_BASE_URL=https://...` when building the `production` release.
- [x] `android.permission.INTERNET` restored in `android/app/src/main/AndroidManifest.xml` alongside `android.permission.CAMERA` (fixes release-build networking).
- [x] Cleartext HTTP allowed only in debug builds for `127.0.0.1` and `10.0.2.2` via `android/app/src/debug/res/xml/network_security_config.xml`.
- [x] `firestore.rules` written and committed in the repository root with role-based access control (`users`, `menuItems`, `orders`).
- [x] Firestore emulator rules suite verified: **10/10 tests** via `npx firebase emulators:exec --only firestore "npm run test:firestore-rules"` (see previous PR #8 run).
- [ ] Deploy verified `firestore.rules` to the production Firebase project `cafeteria-app-9866a`.
- [x] No backend Admin SDK credentials, keystores, `key.properties`, or API keys committed (`android/.gitignore` ignores `key.properties`, `*.jks`, `*.keystore`; `backend/.gitignore` ignores `.env` and service-account JSONs).
- [ ] Audit runtime logs and confirm Gemini API key lives strictly in backend environment variables (Simret's PR).

## Quality
- [x] Static analysis clean: `flutter analyze --fatal-infos` — **No issues found!**.
- [x] Repository failure-path unit tests added in `test/firebase_repositories_test.dart` covering `FirestoreUserRepository`, `FirestoreMenuRepository`, `FirestoreOrderRepository`, and `FirebaseAuthRepository` (**29/29 passed**).
- [x] Full Flutter test suite & line coverage verified: **177/177 tests passed**, **79.1%** line coverage without generated files (`2318/2930`, **79.0%** with generated).
  - `firestore_user_repository.dart`: **92.3%** (`12/13`)
  - `auth_repository.dart`: **94.1%** (`16/17`)
  - `firestore_menu_repository.dart`: **97.1%** (`33/34`)
  - `firestore_order_repository.dart`: **99.0%** (`95/96`)
- [x] Main-story integration tests added in `integration_test/app_flow_test.dart` (login, menu search, cart, checkout HTTP 201 & HTTP 500 failure path, order tracking, staff status update).
- [ ] Run `flutter test integration_test/app_flow_test.dart -d <device>` on an Android emulator or physical device.
- [x] Offline fallback verified in tests for menu browsing (`MenuCacheDataSource` via `shared_preferences`) and local cart persistence (`CartLocalDataSource`).
- [ ] Complete responsive check at `360 px` and `900 px` width + icon-only button labels (`ACCESSIBILITY.md`, Meresiet & Yared).
- [ ] Run TalkBack / large-text check on device (`ACCESSIBILITY.md`).
- [ ] Verify camera permission denied / permanently denied / unavailable outcomes on a physical device (Yared).

## Build & Distribution
- [x] Release signing configuration wired in `android/app/build.gradle.kts` to read from untracked `android/key.properties` (with template `android/key.properties.example`). Falls back to debug signing with a Gradle warning only when `key.properties` is absent so CI builds succeed.
- [ ] Generate upload keystore locally outside git (`keytool -genkey -v -keystore android/upload-keystore.jks ...`), copy `android/key.properties.example` to `android/key.properties`, and store backup securely offline.
- [ ] Build signed production APK/AAB:
  `flutter build apk --release --flavor production --dart-define=API_BASE_URL=https://<your-prod-api>/api/v1 --obfuscate --split-debug-info=build/symbols`
- [ ] Install and smoke-test the signed `production` APK on a physical phone or Android emulator.
- [ ] Create GitHub Release for tag `final` and attach the signed production `.apk` or `.aab`.

## Privacy
- [x] `PRIVACY.md` present in repo root.
- [ ] Confirm `PRIVACY.md` data-safety table covers `CAMERA` permission and Gemini AI data sent (Yared).

## After Release
- [ ] Confirm GitHub Actions CI is green on tag `final`.
- [ ] Confirm tags `proposal`, `m1`, and `m2` were never moved, and do not move `final` after submission.
- [ ] Record user-testing feedback in `USER_TEST.md` (Meresiet) and architectural decisions in `DECISIONS.md` (Simret).
