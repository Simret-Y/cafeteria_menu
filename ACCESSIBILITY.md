# Accessibility Audit — Smart Integrated Cafeteria Menu

Updated on branch `feature/meresiet-ui-accessibility-docs` (base commit `dc686a9`) for **Final Submission** (30 December 2026).

This audit combines:
- Static code inspection and accessibility fixes on **Meresiet's owned customer screens** (`lib/core/theme/`, `lib/features/{auth,menu,cart,orders}/presentation/`).
- Automated verification with `flutter analyze --no-pub --fatal-infos` (**No issues found!**) and `flutter test --no-pub` (**148/148 passed**).
- Read-only review of teammate-owned **QR Scanner** and **AI Recommendations** screens (PR #14, already merged on `main`).

**Device check:** Manual TalkBack (Android) / VoiceOver (iOS) device walkthrough has **not yet been performed** on this machine (Android `cmdline-tools` and `adb` are not installed locally).
**Screens fixed in Stage 1:** Login, Register, `AuthErrorBanner`, Customer Home, Menu Details, `MealVisual`, Cart, Checkout, Order Tracking.
**Checks covered:** Icon-only button labels (`tooltip`), `Semantics` / `liveRegion` announcements, decorative icon exclusion, touch target sizing, responsive layout at `360px` and `900px` widths, text scaling resilience, colour as the only signal, focus order, and contrast.

---

## Pass / Not-Yet Summary

| Check | Status | Notes |
|---|---|---|
| Semantic labels on icon-only buttons (`tooltip`) | **Fixed (owned screens) / Partial app-wide** | All **13** `IconButton`s on `dc686a9` now have explicit `tooltip` labels (including the 4 added in Stage 1 on Register, Customer Home, and Menu Details, plus `StaffDashboardScreen`'s `'Scan Pickup QR'` button). PR #14's updated QR/AI screens should still be verified manually on `main`. |
| Error / offline / quantity screen-reader announcements | **Fixed (owned screens)** | Wrapped `AuthErrorBanner`, `_OfflineCacheBanner`, `CartScreen` persistence banner, `CheckoutScreen` error banner, and `OrderTrackingScreen` error message in `Semantics(liveRegion: true)`. Added `Semantics(liveRegion: true, label: 'Quantity: ...', excludeSemantics: true)` to quantity readouts on `MenuDetailsScreen` and `CartScreen`. |
| Decorative icons / meal visuals | **Fixed (owned screens)** | Marked decorative icons (`Icons.local_cafe`, banner icons, and `MealVisual` fallback icon) with `ExcludeSemantics`. Added optional `semanticLabel` to `MealVisual` for network images (`excludeFromSemantics` when null). |
| Responsive layout at `360px` and `900px` | **Fixed in code / Not yet visually verified** | Fixed `_MenuItemCard` action row overflow (`Wrap`) and `CartScreen` 2-row item card at `360px`. Added centered `ConstrainedBox` max-width wrappers across Login/Register (`480`), Customer Home (`840`), Menu Details (`720`), Cart (`760`/`728`), Checkout (`760`), and Order Tracking (`760`). Runtime screenshot check at `360px` and `900px` is still pending. |
| Touch targets (≥ 48×48 dp) | **Partial** | `MaterialTapTargetSize.padded` explicitly set on `AI Picks` and `Add` buttons (`CustomerHomeScreen`). Standard `FilledButton`, `IconButton`, `RadioListTile`, and `NavigationBar` use Material defaults. Automated `androidTapTargetGuideline` check not yet run. |
| Colour contrast | **Not yet verified** | Uses Material 3 `ColorScheme.fromSeed(seedColor: Color(0xFF2E7D32))` in `AppTheme.light`. Zero hardcoded `Colors.*` remain in `lib/` on `dc686a9`. Automated `textContrastGuideline` and manual contrast ratios still need verification. |
| Text scale (large / 200%) | **Improved in code / Not yet visually verified** | Added `Flexible` and spacing guards to `LoginScreen` title, `_MenuItemCard` name/price, `CartScreen` summary rows, `CheckoutScreen` summary rows, and `OrderTrackingScreen` item/detail rows. Runtime 200% font-scale verification is still pending. |
| Colour as the only signal | **Pass (owned screens)** | Availability badges (`Available` / `Unavailable`), order status chips, and error/offline banners all pair text labels (and/or icons) with colour. |
| Focus order | **Not yet verified** | Logical top-to-bottom column layouts are used; actual TalkBack/VoiceOver swipe order (especially nested `InkWell` + action buttons in `_MenuItemCard`) has not been tested on a device. |

---

## Fixes Completed in Stage 1 (Verified by Analyzer & 148/148 Tests)

| # | Screen / Widget | Fix Applied | File & Evidence |
|---|---|---|---|
| 1 | Register | Added `tooltip: obscurePassword ? 'Show password' : 'Hide password'` to password visibility `IconButton`; aligned `maxWidth` to `480`. Following real Chrome testing (Bug #1), replaced the vague overlapping snackbar with inline `AuthErrorBanner` (`Semantics(liveRegion: true)`) showing actual Firebase error messages, added a loading spinner inside **`Register Account`** (`authSubmittingProvider`), disabled **`Register Account`** and **`Back to Login`** while submitting to prevent double-submission, cleared stale errors on submit/`Back to Login`, and deferred updating `customerDisplayNameProvider` until registration succeeds. | `lib/features/auth/presentation/screens/register_screen.dart` |
| 2 | Login & `AuthErrorBanner` | Excluded decorative `Icons.local_cafe` from semantics; wrapped title in `Flexible`; wrapped `AuthErrorBanner` in `Semantics(liveRegion: true)` with decorative icon excluded. | `lib/features/auth/presentation/screens/login_screen.dart`, `lib/features/auth/presentation/widgets/auth_error_banner.dart` |
| 3 | Customer Home | Added `tooltip: 'Clear search'`; replaced overflowing `_MenuItemCard` action `Row` with `Wrap`; added `8px` gap between name and price; added `ConstrainedBox(maxWidth: 840)` for `900px`; added `tapTargetSize: MaterialTapTargetSize.padded` on `AI Picks` and `Add`; wrapped `_OfflineCacheBanner` in `Semantics(liveRegion: true)` (icon excluded). | `lib/features/menu/presentation/screens/customer_home_screen.dart` |
| 4 | Menu Details | Added `tooltip: 'Decrease quantity'` and `tooltip: 'Increase quantity'`; wrapped quantity text in `Semantics(liveRegion: true, label: 'Quantity: $quantity', excludeSemantics: true)`; added `ConstrainedBox(maxWidth: 720)` for `900px`. | `lib/features/menu/presentation/screens/menu_details_screen.dart` |
| 5 | `MealVisual` | Added optional `semanticLabel` for network images (`excludeFromSemantics: semanticLabel == null`); wrapped decorative icon fallback container in `ExcludeSemantics`. | `lib/features/menu/presentation/widgets/meal_visual.dart` |
| 6 | Cart | Refactored item card into 2-row `Column` so name/price use full width at `360px` and controls sit cleanly below; added `ConstrainedBox` (`760`/`728`) for `900px`; added `Flexible` + `8px` gaps on summary rows; wrapped persistence banner in `Semantics(liveRegion: true)` (icon excluded) and quantity text in `Semantics`. | `lib/features/cart/presentation/screens/cart_screen.dart` |
| 7 | Checkout | Added `ConstrainedBox(maxWidth: 760)` for `900px`; wrapped checkout error banner in `Semantics(liveRegion: true)`; added `Flexible` + `8px` gaps on `Estimated Wait` and `Total` rows. | `lib/features/cart/presentation/screens/checkout_screen.dart` |
| 8 | Order Tracking | Added `ConstrainedBox(maxWidth: 760)` for `900px`; wrapped error state message in `Semantics(liveRegion: true)`; formatted `order.createdAt.toLocal()` as `YYYY-MM-DD HH:mm` (replacing raw `toString()` microseconds); added `Flexible` + `8px` gaps on item and detail rows. | `lib/features/orders/presentation/screens/order_tracking_screen.dart` |
| 9 | Theme | Added shared M3 `snackBarTheme` (floating), `dialogTheme`, and `chipTheme` shape defaults. | `lib/core/theme/app_theme.dart` |

*(Note: The earlier M2 audit note about a custom-painted QR placeholder in `OrderTrackingScreen` is now obsolete — `dc686a9` replaced that screen with live order tracking via `orderByIdProvider`.)*

---

## Remaining Gaps & Issues Found (Not Yet Fixed or Verified)

| # | Screen / Area | Check | Issue / Gap | Owner | Status |
|---|---|---|---|---|---|
| 1 | All screens | TalkBack / VoiceOver | Live screen-reader walkthrough has not been executed on a physical device or emulator. | Meresiet / Team | Pending device check |
| 2 | Customer screens | `360px` / `900px` & 200% text scale | Code fixes applied, but visual overflow screenshots at `360px`, `900px`, and 200% text scale have not yet been captured on a running app. | Meresiet | Pending runtime check |
| 3 | Automated guideline tests | Contrast / tap target / labels | Flutter guideline tests (`textContrastGuideline`, `androidTapTargetGuideline`, `labeledTapTargetGuideline`) have not been added yet. | Tinsae (`test/`) | Not yet added |
| 4 | QR Scanner (PR #14 on `main`) | `liveRegion` & `900px` layout & native settings | Read-only review of merged PR #14 confirmed no `Semantics(liveRegion: true)` on permission-denied / error / verification result states, no `ConstrainedBox` max-width for `900px`, and no native Android/iOS handler for `MethodChannel('cafeteria/camera').invokeMethod('openAppSettings')`. *(Note: `android.permission.CAMERA` IS declared in `android/app/src/main/AndroidManifest.xml`, though `android.permission.INTERNET` is currently missing from `main/AndroidManifest.xml` — only present in `debug`/`profile`.)* | Yared (`qr_scanner/`) / Tinsae (`android/`) | Flagged for follow-up |
| 5 | AI Recommendations (PR #14 on `main`) | `Semantics` & `900px` layout | Read-only review of merged PR #14 found no `ConstrainedBox` max-width for `900px` and no `liveRegion` announcements on loading/error/fallback states. | Yared (`recommendations/`) | Flagged for follow-up |
| 6 | Staff Dashboard | Touch targets & focus order | Order action controls and status updates have not been tested with TalkBack on device. | Yared / Team | Pending device check |

---

## Verification Output Recorded

- `flutter analyze --no-pub --fatal-infos`: **`No issues found! (ran in 8.9s)`**
- `flutter test --no-pub`: **`00:58 +148: All tests passed!`**
- Automated Flutter accessibility guideline tests: **Not yet added** (owned by Tinsae).
- Manual TalkBack / VoiceOver & large-font device check: **Not yet performed** (needs physical phone/emulator).
