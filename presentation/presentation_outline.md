# Final Presentation Outline — Smart Integrated Cafeteria Menu

**Dates:** Monday 4 & Tuesday 5 January 2027 *(tentative)*  
**Format:** Final team presentation *(presenter assignments to be decided by the group)*  
**Suggested Total Time:** ~10–12 minutes (+ Q&A)

> Only verified facts from the repository are included. Items marked `[SYNC]` must be confirmed with the latest `main` branch and project documentation before presenting.

---

## Slide Structure

### Part 1 — Introduction & System Architecture
- **Slide 1 — Title & Problem Statement**
  - *Smart Integrated Cafeteria Menu and Order Management System*
  - Problem: long queues, unknown meal availability, manual order handling, and lack of pickup verification.
  - Project goals and overview of the three user roles: Customer, Cafeteria Staff, and Manager.
- **Slide 2 — System Architecture & Key Decisions**
  - Feature-first Flutter architecture (`lib/core/`, `lib/features/<feature>/{domain,data,presentation}`), Riverpod state management, GoRouter navigation, and Freezed models.
  - Mermaid architecture diagram from `README.md`:
    - Flutter ↔ Firebase Auth & Cloud Firestore (user profiles, live orders, live menu availability)
    - Flutter ↔ FastAPI REST backend (menu, authenticated orders, status updates)
    - FastAPI ↔ Google Gemini API (server-side proxy added in PR #13 on `main`)
  - Summary of the architectural decisions documented in `DECISIONS.md` `[SYNC with main]`.
- **Slide 3 — Backend AI Endpoint & Continuous Integration**
  - `POST /api/v1/recommendations` with server-side `GEMINI_API_KEY`, privacy filtering (menu metadata + preferences only), and graceful fallback when unavailable (PR #13).
  - Automated backend tests (`pytest`, including `test_recommendations.py`).
  - GitHub Actions CI pipeline (`.github/workflows/ci.yml`) running `flutter analyze --fatal-infos`, `flutter test --coverage`, and `python -m pytest tests -v` `[SYNC final CI badge/status]`.

---

### Part 2 — Customer Experience, UI Polish, Accessibility & User Testing
- **Slide 4 — Customer Journey**
  - Firebase Email/Password login & customer-only registration, session restoration.
  - Daily menu browsing, search, category filters, and offline `shared_preferences` cache fallback with banner.
  - Persistent cart (`shared_preferences`), storage error banner, authenticated checkout (`POST /api/v1/orders` with Bearer token; clears cart only on HTTP `201`), and live `OrderTrackingScreen`.
- **Slide 5 — Responsive UI & Accessibility Improvements**
  - Fixed `360px` layouts (`_MenuItemCard` `Wrap` action row, 2-row `CartScreen` item card) and `900px` centered max-width containers across customer screens.
  - Added `tooltip` labels on the remaining unlabeled `IconButton`s (Register, Customer Home, Menu Details), `Semantics(liveRegion: true)` on error/offline banners and quantity readouts, and `ExcludeSemantics` on decorative icons.
  - Formatted timestamps (`YYYY-MM-DD HH:mm`) on `OrderTrackingScreen` and aligned M3 theme defaults in `AppTheme`.
  - Honest status from `ACCESSIBILITY.md`: static & automated test pass vs. pending manual TalkBack/VoiceOver device verification.
- **Slide 6 — User Testing Findings (`USER_TEST.md`)**
  - Summary from 2–3 non-team testers: 3 tasks performed, 2 real problems found, and concrete changes made `[SYNC after real user test session]`.

---

### Part 3 — Device Feature (QR Scanner), AI Consent UX & Privacy
- **Slide 7 — Camera QR Pickup Verification (Device Feature)**
  - Uses `mobile_scanner` (`^7.5.0`) on `QrScannerScreen` integrated with staff order status flow (`ready → completed`).
  - Handles permission denied, retry, camera error/unavailable states, and manual pickup-code fallback; prevents premature or invalid pickup completion.
  - Note follow-up verification item on `openAppSettings` native handler & `CAMERA` permission declaration `[SYNC with main]`.
- **Slide 8 — Consent-Gated AI Recommendations & Privacy**
  - `RecommendationRepository` abstraction with API and local fake/fallback implementations (PR #14 on `main`).
  - Explicit consent & disclosure UI before sending user preferences to the AI service (decline & local fallback remain available).
  - Data-safety summary from `PRIVACY.md` and `AI_FEATURE.md`: no passwords, tokens, or phone numbers sent to Gemini; camera preview never leaves device.

---

### Part 4 — Quality, Security Rules, Flavours & Release
- **Slide 9 — Automated Testing & Security Rules**
  - Full Flutter suite on branch base `dc686a9`: **`flutter analyze --no-pub --fatal-infos` clean**, **`148/148` unit & widget tests passing** `[SYNC final main count & line coverage ≥ 60%]`.
  - `integration_test/` main-story results `[SYNC with main]`.
  - `firestore.rules` enforcement + `test/firestore.rules.test.js` emulator results `[SYNC with main]`.
- **Slide 10 — Flavours, Release Build & Lessons Learned**
  - `development` vs. `production` Android flavours with distinct `applicationId`s, app icon, splash screen, and version `1.0.0+1` `[SYNC with main]`.
  - Signed production `.apk`/`.aab` attached to GitHub Release `final` (no secrets committed).
  - Key takeaways and next improvements (full TalkBack pass, automated accessibility guideline tests, richer manager analytics).

---

## Suggested Live Demo Sequence (~3 min, alongside Slides 4 & 7)
1. **Customer:** Log in → browse menu → show offline/cache banner (optional) → add 2 items to cart → checkout → view live `OrderTrackingScreen`.
2. **Customer (AI):** Open Recommendations → show explicit consent disclosure → accept or decline to show fallback.
3. **Staff:** Open Staff Dashboard → advance order to `ready` → scan/enter pickup code on QR Scanner → mark `completed`.
4. **Manager:** Show Manager Dashboard menu availability toggle updating live.

## Pre-Presentation Checklist
- Confirm `main` CI run on tag `final` is green.
- Replace every `[SYNC]` line above with final verified numbers from `MILESTONE.md`, `USER_TEST.md`, `ACCESSIBILITY.md`, `DECISIONS.md`, `AI_FEATURE.md`, `PRIVACY.md`, and `RELEASE.md`.
- Assign presenters across the four sections before presentation day.
- Keep one backup recorded screen-capture in case live Wi-Fi or backend is unavailable.
