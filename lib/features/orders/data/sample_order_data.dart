import '../../menu/domain/models/menu_item.dart';
import '../domain/models/order.dart';
import '../domain/models/order_item.dart';

// Pre-select a couple of menu items for the sample orders.
// These IDs must match [sampleMenuItems] in sample_menu_data.dart.
final _grillChicken = const MenuItem(
  id: 'menu-004',
  name: 'Grilled Chicken Rice Bowl',
  description: 'Seasoned grilled chicken breast over steamed jasmine rice.',
  price: 85.00,
  category: MenuCategory.lunch,
);

final _coffee = const MenuItem(
  id: 'menu-012',
  name: 'Ethiopian Coffee (Buna)',
  description: 'Traditional Ethiopian black coffee served in a jebena.',
  price: 20.00,
  category: MenuCategory.drink,
);

final _pancakes = const MenuItem(
  id: 'menu-003',
  name: 'Pancakes (3 pcs)',
  description: 'Three golden pancakes served with maple syrup.',
  price: 55.00,
  category: MenuCategory.breakfast,
);

final _samosa = const MenuItem(
  id: 'menu-008',
  name: 'Samosa (2 pcs)',
  description: 'Crispy fried pastry filled with spiced vegetables.',
  price: 25.00,
  category: MenuCategory.snack,
);

/// Pre-seeded sample orders for Milestone 1.
///
/// They represent different stages of the order lifecycle so that the Order
/// Tracking screen and Staff Dashboard can display meaningful prototype data.
final List<Order> sampleOrders = [
  Order(
    id: 'ORD-001',
    customerName: 'Meresiet Z.',
    items: [
      OrderItem(menuItem: _grillChicken, quantity: 1),
      OrderItem(menuItem: _coffee, quantity: 2),
    ],
    status: OrderStatus.preparing,
    createdAt: DateTime.now().subtract(const Duration(minutes: 8)),
    estimatedWaitMinutes: 5,
  ),
  Order(
    id: 'ORD-002',
    customerName: 'Yared G.',
    items: [
      OrderItem(menuItem: _pancakes, quantity: 2),
      OrderItem(menuItem: _coffee, quantity: 1),
    ],
    status: OrderStatus.ready,
    createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
    estimatedWaitMinutes: 0,
  ),
  Order(
    id: 'ORD-003',
    customerName: 'Simret Y.',
    items: [
      OrderItem(menuItem: _samosa, quantity: 3),
    ],
    status: OrderStatus.placed,
    createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
    estimatedWaitMinutes: 10,
  ),
];
