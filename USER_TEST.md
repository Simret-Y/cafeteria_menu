# User Testing Report — Smart Integrated Cafeteria Menu

**Date:** 30 December 2026  
**Build tested:** `main` / `feat/tests-flavors-release` during pre-submission testing

## Participants
1. **Meresiet Zekiros (team member, acting as student customer)** — tested the live registration and login flows with test account `Test Student` (`usertest.demo1@example.com`).
2. **Internal verification notes:** Additional external peer testing with 2–3 non-team student participants is scheduled to be recorded before the live presentation (Monday 4 / Tuesday 5 January 2027).

## Tasks Tested
1. **Task 1 — Register Account:** Enter full name, email, password, and confirm password on the Register screen and submit.
2. **Task 2 — Continue as Customer:** Use the quick customer sign-in button on the Login screen.
3. **Task 3 — Responsive & Accessibility Pass:** Check Customer Home, Menu Details, Cart, Checkout, Order Tracking, Login, and Register layouts and icon-button labels (`ACCESSIBILITY.md`).

## Real Problems Found
1. **Opaque registration failure & Firestore rule mismatch:** Submitting a new account (`Test Student` / `usertest.demo1@example.com`) displayed only a generic `"Registration could not be completed."` message. Investigation found three root causes:
   - `RegisterScreen` and `LoginScreen` swallowed `AuthFailure.message`.
   - `AppUser.toFirestore()` wrote `name` without `createdAt`, which `firestore.rules` rejected (`hasOnly(['displayName', 'email', 'role', 'createdAt', 'updatedAt'])`), and `authStateChanges()` raced with `saveUser()` and signed the user out.
   - `android/app/src/main/AndroidManifest.xml` was missing `android.permission.INTERNET` after an earlier merge (breaking release builds).
2. **`Continue as Customer` button failure:** Relies on a hardcoded Firebase account (`customer@cafeteria.local` / `password123`) and swallowed the underlying Firebase error when that account was unavailable.
3. **Accessibility & layout polish items:** Icon-only buttons (such as password visibility toggle on Register and cart/quantity actions) and narrow-screen layouts needed tooltips/semantic labels and tighter constraints (`ACCESSIBILITY.md`).

## What We Changed
1. **`lib/features/auth/domain/app_user.dart`:** Aligned `toFirestore()` with `firestore.rules` (`displayName`, `email`, `role`, `createdAt`, `updatedAt`) and kept `fromFirestore()` backward-compatible with both `displayName` and `name`.
2. **`lib/features/auth/presentation/providers/auth_providers.dart`:** Added `_isManualAuthInProgress` guard to prevent the `authStateChanges()` race condition and routed errors through `AuthErrorMapper.messageForCode(...)`.
3. **`lib/features/auth/presentation/screens/register_screen.dart` & `login_screen.dart`:** Surfaced real Firebase error messages via `AuthErrorBanner` / SnackBar, guarded duplicate submits, and added tooltips/semantic labels.
4. **`android/app/src/main/AndroidManifest.xml`:** Restored `android.permission.INTERNET` alongside `android.permission.CAMERA`.
5. **Customer screens & `ACCESSIBILITY.md`:** Merged Meresiet's responsive layout and accessibility label updates (`feature/meresiet-ui-accessibility-docs`).
