# Privacy Policy and Data Safety — Smart Integrated Cafeteria Menu

First pass completed for **Milestone 2** (23 December 2026). Every row below matches the current code at tag `m2`. Items planned for Week 14 (camera QR scanning and Google Gemini AI recommendations) are noted separately as not yet active.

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
   - Currently (Milestone 2): nothing is sent to an external AI service.
   - Planned for Final Submission (Week 14): when you request AI meal recommendations, selected food preferences and available menu item metadata (not your password, auth token, or phone number) will be sent to the Google Gemini API through our FastAPI backend.

6. **How to delete it.**  
   - Local cart and cached menu items are removed when you clear the cart, log out, or clear app storage / uninstall the app.
   - Account and order deletion in-app is not yet implemented; email `Simretyitbarek@gmail.com` with your registered email address and the team will remove your Firebase Auth account and Firestore records within 7 days.

7. **Changes.**  
   Updates to this policy are committed to `PRIVACY.md` in the project repository and summarized in milestone release notes before each new version is distributed.

## Data-safety table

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

*Note:* Camera permission (`android.permission.CAMERA`) is **not** declared yet; it will be added and documented in Week 14 when live QR-code scanning is implemented.
