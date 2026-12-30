
# 🍽️ Smart Integrated Cafeteria Menu and Order Management System

![CI](https://github.com/Simret-Y/cafeteria_menu/actions/workflows/ci.yml/badge.svg)

A smart, mobile-based cafeteria management system designed to simplify food ordering, reduce waiting times, and improve cafeteria operations through digital ordering, real-time order management, QR-based pickup verification, and AI-powered meal recommendations.

---


## 📖 About the Project

The **Smart Integrated Cafeteria Menu and Order Management System** is a mobile application developed to modernize traditional cafeteria operations.

The system provides a centralized platform where customers can browse available meals, place orders in advance, monitor order progress, and receive personalized meal recommendations.

At the same time, cafeteria staff can manage incoming orders, update preparation statuses, and verify customer pickups using QR codes. Managers can oversee menu items and their availability.

The project aims to create a more convenient, organized, and efficient cafeteria experience for customers, staff, and management.

## ⚠️ Problem Statement

Traditional cafeteria operations often involve several challenges:

- Long queues and unnecessary waiting times.
- Difficulty knowing which meals are currently available.
- Manual order handling and communication.
- Limited visibility into order preparation progress.
- Inefficient order pickup and verification.
- Lack of personalized meal recommendations.

This project addresses these challenges through an integrated digital platform.

## 🎯 Project Objectives

- Develop a user-friendly mobile cafeteria application.
- Allow customers to browse menus and place advance orders.
- Improve communication between customers and cafeteria staff.
- Provide order tracking and estimated waiting times.
- Introduce QR-based pickup verification.
- Provide AI-powered meal recommendations.
- Simplify menu and availability management for cafeteria managers.

## ✨ Key Features

### 👤 Customer Features

- User registration and login.
- Browse daily cafeteria menus.
- View meal details and availability.
- Add meals to a shopping cart.
- Place advance orders.
- Track order preparation status.
- View estimated waiting times.
- Receive AI-powered meal recommendations.

### 👨‍🍳 Staff Features

- View incoming customer orders.
- Manage order preparation.
- Update order statuses.
- Scan QR codes to verify customer pickups.

### 🧑‍💼 Manager Features

- Access the manager dashboard.
- Manage cafeteria menu items.
- Update meal availability.
- Monitor cafeteria operations.

### 🤖 AI-Powered Recommendations

The system plans to integrate the Google Gemini API to provide meal recommendations based on customer preferences.

This feature aims to help customers discover meals that better match their interests.

## 🛠️ Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform mobile application development |
| Dart | Application programming language |
| Riverpod | State management |
| GoRouter | Application navigation |
| FastAPI | Planned backend API |
| Firebase Authentication | Planned user authentication |
| Cloud Firestore | Planned database |
| Google Gemini API | AI-powered meal recommendations |

**Note:** Some technologies represent the planned project architecture and may not yet be fully integrated.

## 🏗️ System Architecture

The planned system follows a client-server architecture.

```mermaid
flowchart TD
    A[Customer] --> D[Flutter Mobile Application]
    B[Cafeteria Staff] --> D
    C[Manager] --> D

    D --> E[FastAPI Backend]
    E --> F[Firebase Authentication]
    E --> G[Cloud Firestore]
    E --> H[Google Gemini API]

    F --> I[User Authentication]
    G --> J[Menu and Order Data]
    H --> K[Meal Recommendations]
```

## 📂 Project Structure

The Flutter application follows a feature-based architecture to keep the code organized, modular, and maintainable.

```text
cafeteria_menu/
│
├── android/
├── ios/
├── linux/
├── macos/
├── web/
├── windows/
│
├── lib/
│   ├── main.dart
│   │
│   ├── core/
│   │   ├── network/
│   │   │   └── api_client.dart
│   │   ├── router/
│   │   │   └── app_router.dart
│   │   ├── theme/
│   │   │   └── app_theme.dart
│   │   └── widgets/
│   │       ├── app_bottom_nav.dart
│   │       └── placeholder_screen.dart
│   │
│   └── features/
│       ├── auth/
│       ├── menu/
│       ├── cart/
│       ├── orders/
│       ├── staff/
│       ├── manager/
│       ├── qr_scanner/
│       └── recommendations/
│
├── test/
│   ├── navigation_test.dart
│   └── widget_test.dart
│
├── labs/
├── PROPOSAL.md
├── project.yaml
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

## 🚀 Getting Started

### Prerequisites

Before running the application, make sure you have installed:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (course toolchain: **Flutter 3.47.7** / **Dart 3.13.5**; `pubspec.yaml` specifies `sdk: ^3.13.0`)
- [Python 3.11+](https://www.python.org/downloads/) (for the FastAPI REST backend in `backend/`)
- [Git](https://git-scm.com/)
- [Android Studio](https://developer.android.com/studio) or [Visual Studio Code](https://code.visualstudio.com/)

Verify your Flutter installation:

```bash
flutter doctor
```

### Installation

**1. Clone the repository**

```bash
git clone https://github.com/Simret-Y/cafeteria_menu.git
```

**2. Navigate into the project directory**

```bash
cd cafeteria_menu
```

**3. Install dependencies**

```bash
flutter pub get
```

## ▶️ Running the Application

### Firebase Setup (Authentication, User Profiles & Live Order Sync)

The app is configured for Firebase project `cafeteria-app-9866a` (`lib/firebase_options.dart` and `android/app/google-services.json`, supporting **Web**, **Android**, and **iOS**).

Before running live authentication and Firestore sync:
1. Open the [Firebase Console](https://console.firebase.google.com/) and select project **`cafeteria-app-9866a`**.
2. Go to **Build → Authentication → Sign-in method** and enable **Email/Password**.
3. Go to **Build → Cloud Firestore** and confirm the database exists (`users/{uid}`, `menuItems/{itemId}`, and `orders/{orderId}`).
4. Deploy the security rules in `firestore.rules` (enforces `role: "customer"` on self-signup, user-scoped order reads, and staff/manager-only updates).
5. Ensure `android/app/google-services.json` matches Android `applicationId` / `MainActivity` package `com.cafeteria.cafeteria_app`.

### Backend API URLs (Customer Menu & Checkout)

| Platform | Default FastAPI Base URL |
|---|---|
| **Chrome / Flutter Web** | `http://127.0.0.1:8000/api/v1` |
| **Android Emulator** | `http://10.0.2.2:8000/api/v1` |

You can override the URL at run time using `--dart-define=API_BASE_URL=<url>`. Android debug builds allow cleartext HTTP only to `127.0.0.1` and `10.0.2.2` via `android/app/src/debug/res/xml/network_security_config.xml`.

### Startup Instructions

**1. Configure and start the FastAPI backend** (from `backend/`):

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
# Edit .env with FIREBASE_PROJECT_ID and either GOOGLE_APPLICATION_CREDENTIALS
# (path to a service account JSON outside git) or FIRESTORE_EMULATOR_HOST.
python -m uvicorn app.main:app --reload
```

On macOS/Linux, activate the virtual environment with `source .venv/bin/activate` and copy `.env.example` with `cp .env.example .env`.

Swagger docs are available at `http://127.0.0.1:8000/docs`.

**2. Run backend unit tests** (no live Firebase credentials required; uses fakes):

```powershell
cd backend
.\.venv\Scripts\python.exe -m pytest tests -v
```

**3. Run the Flutter app**:

List available devices:

```bash
flutter devices
```

Run on **Chrome**:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Run on an **Android emulator**:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

### Android Flavours (`development` & `production`)

- **Development** (`com.cafeteria.cafeteria_app.dev`, `Smart Cafeteria Dev`, uses Firebase emulators + local REST):

```bash
flutter run --flavor development --dart-define=USE_FIREBASE_EMULATOR=true --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

- **Production** (`com.cafeteria.cafeteria_app`, `Smart Cafeteria`, real Firebase + HTTPS backend):

```bash
flutter run --flavor production --dart-define=API_BASE_URL=https://<your-prod-api>/api/v1
```

- **Signed production release build** (reads untracked `android/key.properties`, template at `android/key.properties.example`):

```bash
flutter build apk --release --flavor production --dart-define=API_BASE_URL=https://<your-prod-api>/api/v1 --obfuscate --split-debug-info=build/symbols
```

### Customer Verification Checklist

1. **Auth & Roles:** Register a new customer account, verify a `users/{uid}` document is created in Firestore with `role: "customer"`, sign out, sign back in, and restart the app to confirm session restoration.
2. **Menu & Offline Fallback:** Verify meals load from `GET /api/v1/menu`; stop the backend and refresh to verify cached items appear with the offline banner (parse/4xx errors remain visible).
3. **Cart Persistence:** Add items, restart the app, and confirm cart contents persist locally via `shared_preferences`. Storage save/load failures display a dismissible warning banner on the Cart screen.
4. **Checkout & Live Tracking:** Submit an order (sends `POST /api/v1/orders` with `Authorization: Bearer <Firebase ID token>`) and confirm the cart clears only on HTTP `201`. On failure (`400`, `401`, `409`, `500`, or network error), confirm the error banner appears and cart items are preserved. After checkout, `OrderTrackingScreen` listens to live Firestore status updates when Firebase is initialized.

## 🧪 Testing & Continuous Integration

Run static code analysis (strict, matching course grading):

```bash
flutter analyze --fatal-infos
```

Run the automated Flutter tests with line coverage:

```bash
flutter test --coverage
```

Run the end-to-end integration tests (on an emulator or connected device):

```bash
flutter test integration_test/app_flow_test.dart -d <device>
```

Run the Firestore security rules tests against the emulator:

```bash
npx firebase emulators:exec --only firestore "npm run test:firestore-rules"
```

Run the FastAPI backend tests (from `backend/`):

```bash
pytest tests -v
```

**GitHub Actions CI (`.github/workflows/ci.yml`):** Automatically runs `flutter pub get`, `flutter analyze --fatal-infos`, `flutter test --coverage`, and backend `pytest` on `main`, `feature/**`, `integration/**`, pull requests, and the `final` tag.

## 📋 Final Submission & Governance Docs

- [MILESTONE.md](MILESTONE.md) — Final submission report, PR authorship/reviews, self-score, and test/coverage output
- [AI_USAGE.md](AI_USAGE.md) — Per-member AI tool usage, errors found, and verification notes
- [AI_FEATURE.md](AI_FEATURE.md) — AI recommendations architecture, consent, privacy, and fallback
- [DECISIONS.md](DECISIONS.md) — Architectural decisions and trade-offs
- [RELEASE.md](RELEASE.md) — Release checklist (flavours, signing, icon, splash, CI)
- [PRIVACY.md](PRIVACY.md) — Privacy policy, permissions, and data-safety table
- [ACCESSIBILITY.md](ACCESSIBILITY.md) — Accessibility audit and fixes
- [USER_TEST.md](USER_TEST.md) — Real user testing observations and fixes
- [presentation/presentation_outline.md](presentation/presentation_outline.md) — Presentation slide outline

## 👥 Development Team

This project is developed collaboratively by four Computer Science students.

| Team Member | Responsibility |
|---|---|
| **Simret Yitbarek** | Core Architecture, Navigation and Application Integration |
| **Meresiet Zekiros** | Customer-Facing Interface |
| **Tinsae Ayshesim** | Models, Repositories, Database Logic and State Management |
| **Yared Gebre** | Staff and Manager Dashboards, QR Scanner and AI Recommendations |

## 📊 Project Status

The project is being developed incrementally.



## 🎓 Academic Project

Developed as a collaborative university software engineering project.

**Project Name:** Smart Integrated Cafeteria Menu and Order Management System

**Platform:** Flutter Mobile Application


