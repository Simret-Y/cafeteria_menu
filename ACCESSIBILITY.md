# Accessibility Audit — Smart Integrated Cafeteria Menu

First pass completed for **Milestone 2** (23 December 2026). This pass records a static code inspection of the current screens and flags all manual device checks still open for Week 14.

**Device:** Manual TalkBack / VoiceOver device pass **not yet performed** (Android `cmdline-tools` not configured locally during M2; scheduled for Week 14).  
**Screens reviewed (code inspection):** Login, Register, Customer Home, Menu Details, Cart, Checkout, Order Tracking, Staff Dashboard, Manager Dashboard.  
**Checks:** labels, focus order, contrast, touch targets, text scale 200 %, colour as the only signal.

## Pass / Not-yet summary

| Check | Status | Notes |
|---|---|---|
| Semantic labels on form fields & navigation icons | **Partial** | `TextFormField` labels and `AppBottomNav` destination labels are set; icon-only quantity buttons (`+`/`-`) and QR painter need explicit `Semantics` labels. |
| Focus order | **Not yet verified** | Logical top-to-bottom column layouts are used; TalkBack traversal order not yet tested on device. |
| Colour contrast | **Not yet verified** | Uses Material 3 `ColorScheme.fromSeed` in `AppTheme.light`; contrast ratios for error/warning banners and status chips need automated + manual contrast check. |
| Touch targets (≥ 48×48 dp) | **Partial** | Material `FilledButton`, `ElevatedButton`, `RadioListTile`, and `NavigationBar` meet 48 dp; compact chips/icon buttons on Staff and Menu Details screens need device verification. |
| Text scale 200 % | **Not yet verified** | Forms use `SingleChildScrollView` and lists scroll, but horizontal rows (price/subtotal/order header chips) have not yet been tested at 200 % font scale for overflow. |
| Colour as the only signal | **Partial** | Order status chips and error banners include both icons and text labels alongside colour. |

## Issues found (initial code audit)

| # | Screen | Check | What goes wrong | Who is affected | Severity | Fix | Fixed and checked with TalkBack? |
|---|---|---|---|---|---|---|---|
| 1 | Order Tracking | Labels | Custom-painted QR code placeholder lacks an explicit `Semantics` label describing the order pickup token. | Screen-reader users (blind / low vision) | makes use harder | Wrap QR widget in `Semantics(label: 'Pickup QR code for token ...')`. | Not yet |
| 2 | Customer Home & Menu Details | Labels | Icon-only add/increment/decrement buttons and meal visuals may announce generic or missing descriptions. | Screen-reader users | makes use harder | Add `tooltip` / `Semantics(label: ...)` to quantity and cart icon buttons; mark decorative icons `excludeSemantics`. | Not yet |
| 3 | Checkout & Cart | Text scale 200 % | Horizontal `Row` widgets showing line item totals and estimated wait have not been tested for wrapping/overflow at 200 % scale. | Low-vision users using large text | makes use harder | Wrap labels with `Flexible`/`Expanded` or switch to `Wrap` if overflow occurs during 200 % scale testing. | Not yet |
| 4 | Staff Dashboard | Touch targets & focus order | Status action controls inside order cards need on-device verification for 48×48 dp hit targets and logical swipe order. | Motor-impairment & screen-reader users | minor | Confirm button padding/constraints and test with TalkBack before final submission. | Not yet |
| 5 | All screens | Live screen-reader pass | Full TalkBack (Android) and VoiceOver (iOS) walkthrough has not been run yet. | Screen-reader users | blocks use (verification gap) | Run manual TalkBack audit on at least two screens per member before Week 14. | Not yet |

Severity: **blocks use** (cannot finish the task), **makes use harder** (can finish with effort or a guess), **minor** (noticeable, does not slow them down).

**Problems the automated tests reported:**  
None yet — Flutter guideline tests (`textContrastGuideline`, `androidTapTargetGuideline`, `labeledTapTargetGuideline`) have not been added yet and are planned for Week 14.

**Problems only TalkBack or the large font showed:**  
Pending manual device audit in Week 14.
