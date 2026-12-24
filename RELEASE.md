# Release Checklist — Smart Integrated Cafeteria Menu

First pass completed for **Milestone 2** (23 December 2026). Checked items (`[x]`) are done and verified in code or automated tests; unchecked items (`[ ]`) remain open for the final submission (Week 14).

## Identity
- [x] Application ID set in `android/app/build.gradle.kts` (`com.cafeteria.cafeteria_app`) and matched by `android/app/google-services.json` and `MainActivity.kt`.
- [x] Version and build number configured in `pubspec.yaml` (`1.0.0+1`).
- [ ] User-facing Android app label updated from `cafeteria_app` to `Smart Cafeteria` in `android/app/src/main/AndroidManifest.xml`.
- [ ] Custom launcher icon configured (currently using default Flutter launcher icon).
- [ ] Custom native splash screen configured (currently using default Flutter launch screen).

## Configuration
- [ ] Configure separate `development` and `production` flavours / build configs (currently using default debug/release build types and `--dart-define=API_BASE_URL`).
- [ ] Deploy the FastAPI backend to a production HTTPS endpoint and set the production `API_BASE_URL` (currently defaults to `http://127.0.0.1:8000/api/v1` on web and `http://10.0.2.2:8000/api/v1` on Android emulator).
- [x] Cleartext HTTP allowed only in debug builds for `127.0.0.1` and `10.0.2.2` via `android/app/src/debug/res/xml/network_security_config.xml`.
- [x] `firestore.rules` written and committed in the repository root with role-based access control (`users`, `menuItems`, `orders`).
- [ ] Deploy and emulator-test `firestore.rules` against the Firebase project `cafeteria-app-9866a`.
- [x] No backend Admin SDK credentials or private keys committed (`backend/.gitignore` excludes `.env`, `*service-account*.json`, `*firebase-adminsdk*.json`).
- [ ] Audit runtime logging and remove any debug-only output before release.
- [ ] Restrict Gemini API key strictly to the FastAPI backend once AI recommendations are implemented in Week 14.

## Quality
- [x] Static analysis clean: `flutter analyze --fatal-infos` has completed with **No issues found!** after the PR #8 integration repair.
- [x] Full Flutter coverage suite passed: **148/148 tests**.
- [x] Firestore emulator rules suite passed: **10/10 tests** via `npx firebase emulators:exec --only firestore "npm run test:firestore-rules"`.
- [x] Backend `pytest` suite: **34 tests passed, 16 subtests passed** after installing `backend/requirements.txt` and pytest.
- [x] Line coverage measured from `coverage/lcov.info`: **73.64%** (2,159 of 2,932 measured lines).
- [x] Offline fallback verified in tests for menu browsing (`MenuCacheDataSource` via `shared_preferences`) and local cart persistence (`CartLocalDataSource`).
- [ ] Full manual accessibility audit with TalkBack (Android) and VoiceOver (iOS) on a physical device or emulator (see `ACCESSIBILITY.md`).
- [ ] Verify layout at 200 % system text scale across all screens.
- [ ] Verify dark theme support (only light theme `AppTheme.light` is currently configured).
- [ ] Verify localization/language support if multi-language is added (currently English only).
- [ ] Verify denied-permission UX once camera QR scanning is implemented in Week 14.

## Build & Distribution
- [ ] Configure release signing keystore in `android/app/build.gradle.kts` (currently uses debug signing config).
- [ ] Store release keystore and passwords securely outside git and document backup procedure.
- [ ] Build obfuscated release APK/AAB with debug symbols preserved (`--obfuscate --split-debug-info=...`).
- [ ] Check final release APK/AAB binary size and test installation on a physical Android device.
- [ ] Document tester installation instructions and feedback channel (direct signed APK or Play internal test track).

## Privacy
- [x] Initial `PRIVACY.md` and data-safety table drafted to match current permissions (`INTERNET`) and data stores (`shared_preferences`, Firebase Auth, Cloud Firestore, FastAPI backend).
- [ ] Re-verify `PRIVACY.md` and data-safety table after camera QR scanning and Gemini AI recommendations are added in Week 14.

## After Release
- [ ] Configure crash reporting / error monitoring for production builds (e.g., Crashlytics or Sentry).
- [ ] Collect feedback from test customers, cafeteria staff, and managers (stakeholders from `PROPOSAL.md`).
- [x] Tag milestone commits (`proposal`, `m1`, and `m2` for Milestone 2) and keep previous tags unchanged.
