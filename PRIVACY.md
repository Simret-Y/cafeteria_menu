# Privacy Policy and Data Safety — Smart Integrated Cafeteria Menu

Camera QR scanning and consent-gated AI recommendations are implemented in
the Flutter app. The local fake recommendation repository is active by
default. The remote API implementation exists but is not active by default.
Platform permission availability and live backend/Gemini processing still
depend on deployment configuration.

## Privacy policy

1. **Who we are.**  
   Smart Integrated Cafeteria Menu and Order Management System is a university software engineering project developed by Simret Yitbarek, Yared Gebre, Tinsae Aysheshim, and Meresiet Zekiros. For privacy questions or deletion requests, contact the project team via `Simretyitbarek@gmail.com`.

2. **What the app collects.**  
   When you register, sign in, or place an order, the app collects:
   - Your full name and email address (and password, handled solely by Firebase Authentication).
   - Your account role (`customer`, `staff`, or `manager`).
   - Your phone number and optional pickup note when you place an order at checkout.
   - Your order details: selected menu items, quantities, unit prices, total amount, payment method (`counter`), order status, estimated wait time, and pickup token.

3. **Why.**  
   - Name, email, password, and role: to create your account, authenticate you, and show the right screen for customers, staff, or managers.
   - Phone number, pickup note, and order details: to prepare your meal, show live order progress, calculate estimated waiting times, and verify pickup at the counter.

4. **Where it is stored, and who can see it.**  
   - **Firebase Authentication (`cafeteria-app-9866a`)**: stores your sign-in credentials.
   - **Cloud Firestore (`cafeteria-app-9866a`)**: stores user profiles (`users/{uid}`), menu items (`menuItems/{itemId}`), and orders (`orders/{orderId}`). Per `firestore.rules`, a customer can read only their own profile and orders; staff and managers can read orders to prepare them; managers update menu availability.
   - **FastAPI REST backend**: reads/writes menu items and orders using Firebase Admin credentials and verifies your Firebase ID token on protected endpoints.
   - **On your phone (`shared_preferences`)**: stores a local copy of your cart and the latest menu catalog so your cart survives app restarts and the menu can still be viewed offline. This local cache is not sent anywhere on its own.

5. **What leaves the phone without being stored.**  
   - The default local fake recommendation repository does not send preferences
     to an external AI service.
   - When the API repository is selected and the user explicitly consents,
     selected food preferences are sent to the cafeteria backend. Relevant
     menu information and preferences may be forwarded to Google Gemini by
     the backend. Flutter does not call Gemini directly.

6. **How to delete it.**  
   - Local cart and cached menu items are removed when you clear the cart, log out, or clear app storage / uninstall the app.
   - Account and order deletion in-app is not yet implemented; email `Simretyitbarek@gmail.com` with your registered email address and the team will remove your Firebase Auth account and Firestore records within 7 days.

7. **Changes.**  
   Updates to this policy are committed to `PRIVACY.md` in the project repository and summarized in milestone release notes before each new version is distributed.

## Data-safety table

The feature-level data-safety entries below describe the implemented Flutter
surfaces:

| Feature | Data collected or accessed | Purpose | Destination | User control |
|---|---|---|---|---|
| Authentication | Authentication information, including Firebase credentials and account identity | Account access and role-based app access | Existing Firebase Authentication and cafeteria backend | Sign in or sign out; the app requires authentication for protected operations |
| Menu | Menu item names, descriptions, categories, prices, availability, preparation times, and images | Display cafeteria meals | Existing Firebase/Firestore or cafeteria FastAPI menu service; local menu cache may remain on the phone | Menu browsing does not require AI consent; the user can avoid AI recommendations |
| Orders | Order items, quantities, prices, order status, pickup and tracking information | Process and track cafeteria orders | Existing Firebase/Firestore and cafeteria backend | The user chooses to place an order and can avoid AI recommendations |
| QR Scanner | Camera access and QR code values used to identify an order | Scan a cafeteria order QR code | QR values are processed by the app against current order data; the camera preview is not sent to an AI service | Camera permission is requested when the user starts the scanner; denial prevents scanning; retry is available; manual pickup-code entry remains available |
| AI Recommendations | Preferred categories, maximum price, and excluded ingredients | Generate cafeteria meal recommendations | Local fake mode: device-local menu ranking only. API mode: cafeteria FastAPI backend; relevant menu information and selected preferences may be forwarded to Google Gemini | Explicit consent is required before any request; the user can decline, change preferences, or use the default local fallback |

### AI and camera choices

- AI recommendations do not start when the recommendations screen opens.
- The app displays an explicit disclosure and requires **Agree and Continue**
  before sending preferences.
- Choosing **Cancel / Not Now** sends no recommendation request and keeps AI
  inactive.
- The cafeteria backend is the third-party service boundary for recommendation
  requests. If the backend uses Gemini, Google may process relevant menu
  information and selected preferences submitted by the backend.
- Passwords, authentication tokens, and phone numbers must not be sent to
  Gemini.
- In API mode, the app minimizes recommendation request data to preferred categories,
  maximum price, and excluded ingredients.
- The local fake recommendation repository can rank existing menu items
  without calling the backend or Gemini.
- Camera access is requested for QR scanning. If permission is denied, the app
  explains the requirement and offers retry and settings guidance. Direct
  settings opening is not verified by this repository because no native
  implementation for the Flutter settings channel was found. If access remains
  unavailable, scanning cannot proceed; manual pickup-code entry remains
  available.

| Data | Collected? | Why | Shared with a third party? | Optional for the user? | Encrypted in transit? | Can the user delete it? | Where in the code |
|---|---|---|---|---|---|---|---|
| Full name | Yes | Account profile & order identification | Firebase (Google) & team FastAPI backend | No (required at registration/checkout) | Yes for Firebase; **Not yet** for local dev HTTP backend (HTTPS planned for prod) | By email request (in-app deletion not yet built) | `lib/features/auth/presentation/providers/auth_providers.dart`, `lib/features/cart/presentation/screens/checkout_screen.dart` |
| Email address | Yes | Authentication & account lookup | Firebase Authentication (Google) | No | Yes | By email request | `lib/features/auth/presentation/providers/auth_providers.dart`, `lib/features/auth/data/repositories/firestore_user_repository.dart` |
| Password | Yes | Sign-in credential | Firebase Authentication (Google) only (never stored in Firestore or FastAPI) | No | Yes | By email request | `lib/features/auth/presentation/providers/auth_providers.dart` |
| Account role (`customer`/`staff`/`manager`) | Yes | Role-based navigation and API/Firestore authorization | Firebase (Google) & team FastAPI backend | No (assigned `customer` on signup) | Yes for Firebase; **Not yet** for local dev HTTP backend | By email request | `firestore.rules`, `backend/app/core/auth.py`, `lib/features/auth/data/repositories/firestore_user_repository.dart` |
| Phone number | Yes | Order pickup contact | Firebase (Google) & team FastAPI backend | No (required at checkout) | Yes for Firebase; **Not yet** for local dev HTTP backend | By email request | `lib/features/cart/presentation/screens/checkout_screen.dart`, `backend/app/schemas/order.py` |
| Pickup note | Yes (when entered) | Preparation/pickup instructions | Firebase (Google) & team FastAPI backend | Yes | Yes for Firebase; **Not yet** for local dev HTTP backend | By email request | `lib/features/cart/presentation/screens/checkout_screen.dart`, `backend/app/schemas/order.py` |
| Order items, total, status, wait time, pickup token | Yes | Order fulfillment, live tracking, pickup verification | Firebase (Google) & team FastAPI backend | No (to place an order) | Yes for Firebase; **Not yet** for local dev HTTP backend | By email request | `lib/features/orders/data/repositories/firestore_order_repository.dart`, `backend/app/repositories/order_repository.py` |

**Stays on the phone (not collected):**
- Active shopping cart contents before checkout (`shared_preferences`, via `lib/features/cart/data/datasources/cart_local_data_source.dart`).
- Cached menu catalog snapshot and cache timestamp (`shared_preferences`, via `lib/features/menu/data/datasources/menu_cache_data_source.dart`).

**Permissions and why each is needed:**

| Permission (from `AndroidManifest.xml`) | Used for | Data it gives the app |
|---|---|---|
| `android.permission.INTERNET` | Connecting to Firebase Authentication, Cloud Firestore, and the FastAPI REST backend. | Network access only; does not grant access to contacts, files, location, or sensors. |

*Note:* Camera permission declaration and native settings behavior must be
verified in the Android/iOS platform projects. This Flutter-owned change does
not add or claim a native settings implementation.
