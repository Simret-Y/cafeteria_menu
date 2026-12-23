
# 🍽️ Smart Integrated Cafeteria Menu and Order Management System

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
| FastAPI | REST API and server-side order/menu operations |
| Firebase Authentication | User authentication |
| Cloud Firestore | Backend persistence for users, menu items, and orders |
| Google Gemini API | AI-powered meal recommendations |

**Note:** Google Gemini recommendations remain planned; the backend and Firebase
authentication/Firestore integration are implemented.

## 🏗️ System Architecture

The system follows a client-server architecture. Flutter uses FastAPI for REST
business operations, while Firebase Authentication identifies users and
Firestore stores user, menu, and order data.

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

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- [Dart SDK](https://dart.dev/get-dart)
- [Git](https://git-scm.com/)
- [Android Studio](https://developer.android.com/studio) or [Visual Studio Code](https://code.visualstudio.com/)

Verify your Flutter installation:

```bash
flutter doctor
```

### Installation

**1. Clone the repository**

```bash
git clone YOUR_REPOSITORY_URL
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

### FastAPI backend

The backend requires Python 3.10 or newer. From the repository root, create and
activate a virtual environment, then install the pinned dependencies:

```powershell
cd backend
py -3 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Configure Firebase Admin in `backend/.env`:

| Variable | Purpose |
|---|---|
| `FIREBASE_PROJECT_ID` | Firebase project used by Admin SDK and Firestore |
| `GOOGLE_APPLICATION_CREDENTIALS` | Path to a service-account JSON file stored outside this repository |
| `FIRESTORE_EMULATOR_HOST` | Optional Firestore emulator address, for example `127.0.0.1:8080` |

For local development, create a service account with the required Firebase
Authentication verification and Firestore access, store its JSON outside the
repository, and set `GOOGLE_APPLICATION_CREDENTIALS` to its path. Application
Default Credentials can be used instead. Never commit service-account files or
private keys; `backend/.env` is ignored by Git.

Enable Cloud Firestore for the Firebase project and create/seed the
`users`, `menuItems`, and `orders` collections. User profiles must have a
`role` of exactly `customer`, `staff`, or `manager`. Menu documents use the
canonical fields `name`, `description`, `price`, `imageUrl`, `category`,
`isAvailable`, and `preparationTime`. Orders are written by FastAPI using
server-calculated prices and Firestore server timestamps.

Start the API from the `backend/` directory:

```bash
uvicorn app.main:app --reload
```

Swagger UI: <http://127.0.0.1:8000/docs>

### Flutter API URLs

Run these commands from the repository root. Start the backend with
`--host 0.0.0.0` to allow a physical device on the same network to connect.

Chrome on the development computer:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Android emulator:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

Physical Android/iOS device (replace with the computer's LAN IP):

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.25:8000/api/v1
```

The computer and device must be on the same network and the host firewall must
allow inbound connections to port 8000. Firebase client configuration for
Chrome, Android, and iOS is in `lib/firebase_options.dart`; Firebase Admin
credentials are separate and must never be embedded in the Flutter app.

To list available devices:

```bash
flutter devices
```

## 🧪 Testing

From `backend/`, run backend tests and Python compilation checks:

```powershell
python -m unittest discover -s tests -v
python -m compileall -q app tests
```

From the repository root, resolve Flutter packages and run analysis/tests:

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test --coverage
```

`coverage/lcov.info` contains the Flutter test coverage report. For the backend,
use `python -m unittest discover -s tests -v` from `backend/`.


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


