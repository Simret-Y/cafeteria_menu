# MILESTONE.md — Cafeteria App Milestone 1

## Team Members

| Name | GitHub Username | Role |
|------|----------------|------|
| Simret Yitbarek | @simret | Core architecture & navigation |
| Meresiet Zekiros | @meresiet | Customer-facing UI |
| Tinsae Aysheshim | @tinsa | Models, repositories & order tracking |
| Yared Gebre | @yared | Staff, manager & prototype feature screens |

---

## Pull Requests

### Tinsae Aysheshim (this PR)

**Branch**: `feature/tinsae-models-repositories`

**What was implemented:**
- Freezed `MenuItem` model with `MenuCategory` enum
- Abstract `MenuRepository` + `InMemoryMenuRepository` with 14 sample items
- Freezed `CartItem` model with `subtotal` computed getter
- `CartNotifier` (Riverpod) with add, remove, updateQuantity, clearCart, totalPrice, totalItems
- Freezed `OrderItem` and `Order` models with `OrderStatus` enum + extension helpers
- Abstract `OrderRepository` + `InMemoryOrderRepository` with 3 sample orders
- `OrderNotifier` (Riverpod) with `createOrder` and `updateStatus`
- Derived providers: `activeOrdersProvider`, `latestOrderProvider`, `cartTotalProvider`, `cartItemCountProvider`
- Order Tracking screen with status stepper, wait time card, order summary, and QR placeholder
- Cart unit tests (12 test cases)
- Order unit tests (15 test cases)

**Files changed:**
- `lib/features/menu/domain/models/menu_item.dart`
- `lib/features/menu/domain/repositories/menu_repository.dart`
- `lib/features/menu/data/sample_menu_data.dart`
- `lib/features/menu/data/repositories/in_memory_menu_repository.dart`
- `lib/features/menu/presentation/providers/menu_provider.dart`
- `lib/features/cart/domain/models/cart_item.dart`
- `lib/features/cart/presentation/providers/cart_provider.dart`
- `lib/features/orders/domain/models/order_item.dart`
- `lib/features/orders/domain/models/order.dart`
- `lib/features/orders/domain/repositories/order_repository.dart`
- `lib/features/orders/data/sample_order_data.dart`
- `lib/features/orders/data/repositories/in_memory_order_repository.dart`
- `lib/features/orders/presentation/providers/order_provider.dart`
- `lib/features/orders/presentation/screens/order_tracking_screen.dart`
- `test/cart_test.dart`
- `test/order_test.dart`

**Tests:**
- `flutter test test/cart_test.dart` → ✅ All pass
- `flutter test test/order_test.dart` → ✅ All pass

---

### Simret Yitbarek
> *[Simret: Add your PR details here]*

**Branch**: `feature/simret-core-navigation`

**What was implemented:** ...

---

### Meresiet Zekiros
> *[Meresiet: Add your PR details here]*

**Branch**: `feature/meresiet-customer-ui`

**What was implemented:** ...

---

### Yared Gebre
> *[Yared: Add your PR details here]*

**Branch**: `feature/yared-staff-manager`

**What was implemented:** ...

---

## Test Results

```
flutter test
```

| Test File | Status |
|-----------|--------|
| test/cart_test.dart | ✅ Pass |
| test/order_test.dart | ✅ Pass |
| test/auth_test.dart | *(Simret/Meresiet)* |
| test/menu_test.dart | *(Meresiet)* |
| test/navigation_test.dart | *(Simret)* |
| test/staff_test.dart | *(Yared)* |

---

## Self-Assessment

### Tinsae Aysheshim
- ✅ Implemented all assigned models and repositories.
- ✅ Cart state management with full Riverpod integration.
- ✅ Order state management shared with staff dashboard via `activeOrdersProvider`.
- ✅ Order Tracking screen with UI.
- ✅ 12 cart unit tests, 15 order unit tests.
- ✅ One PR authored, reviewed peers' PRs.
