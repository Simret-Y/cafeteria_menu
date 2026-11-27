import '../domain/models/menu_item.dart';

/// Sample in-memory menu data for Milestone 1 prototype.
///
/// This data stands in for a real backend/database connection,
/// which will be introduced in Milestone 2.
final List<MenuItem> sampleMenuItems = [
  // ── Breakfast ────────────────────────────────────────────────────────────
  const MenuItem(
    id: 'menu-001',
    name: 'Scrambled Eggs & Toast',
    description:
        'Fluffy scrambled eggs served with two slices of whole-wheat toast and a pat of butter.',
    price: 45.00,
    category: MenuCategory.breakfast,
  ),
  const MenuItem(
    id: 'menu-002',
    name: 'Oatmeal Porridge',
    description:
        'Warm oatmeal topped with fresh banana slices, honey and a sprinkle of cinnamon.',
    price: 35.00,
    category: MenuCategory.breakfast,
  ),
  const MenuItem(
    id: 'menu-003',
    name: 'Pancakes (3 pcs)',
    description:
        'Three golden pancakes served with maple syrup and fresh strawberries.',
    price: 55.00,
    category: MenuCategory.breakfast,
  ),

  // ── Lunch ─────────────────────────────────────────────────────────────────
  const MenuItem(
    id: 'menu-004',
    name: 'Grilled Chicken Rice Bowl',
    description:
        'Seasoned grilled chicken breast over steamed jasmine rice with sautéed vegetables.',
    price: 85.00,
    category: MenuCategory.lunch,
  ),
  const MenuItem(
    id: 'menu-005',
    name: 'Vegetable Pasta',
    description:
        'Penne pasta tossed in a rich tomato sauce with bell peppers, zucchini and mushrooms.',
    price: 70.00,
    category: MenuCategory.lunch,
  ),
  const MenuItem(
    id: 'menu-006',
    name: 'Lentil Soup & Bread',
    description:
        'Hearty Ethiopian-style red lentil soup served with freshly baked injera bread.',
    price: 60.00,
    category: MenuCategory.lunch,
  ),
  const MenuItem(
    id: 'menu-007',
    name: 'Fish Fillet Combo',
    description:
        'Pan-fried tilapia fillet served with rice and a crisp garden salad.',
    price: 95.00,
    category: MenuCategory.lunch,
  ),

  // ── Snacks ────────────────────────────────────────────────────────────────
  const MenuItem(
    id: 'menu-008',
    name: 'Samosa (2 pcs)',
    description:
        'Crispy fried pastry filled with spiced vegetables and served with chilli dip.',
    price: 25.00,
    category: MenuCategory.snack,
  ),
  const MenuItem(
    id: 'menu-009',
    name: 'Fruit Salad',
    description:
        'A refreshing mix of seasonal fruits: mango, papaya, watermelon and grapes.',
    price: 30.00,
    category: MenuCategory.snack,
  ),
  const MenuItem(
    id: 'menu-010',
    name: 'Cheese Sandwich',
    description: 'Toasted white bread with cheddar cheese, tomato and lettuce.',
    price: 40.00,
    category: MenuCategory.snack,
  ),

  // ── Drinks ────────────────────────────────────────────────────────────────
  const MenuItem(
    id: 'menu-011',
    name: 'Fresh Orange Juice',
    description: 'Freshly squeezed orange juice served chilled (500 ml).',
    price: 30.00,
    category: MenuCategory.drink,
  ),
  const MenuItem(
    id: 'menu-012',
    name: 'Ethiopian Coffee (Buna)',
    description:
        'Traditional Ethiopian black coffee served in a jebena, with optional sugar.',
    price: 20.00,
    category: MenuCategory.drink,
  ),
  const MenuItem(
    id: 'menu-013',
    name: 'Mineral Water',
    description: 'Still mineral water, 500 ml bottle.',
    price: 15.00,
    category: MenuCategory.drink,
  ),
  const MenuItem(
    id: 'menu-014',
    name: 'Mango Smoothie',
    description: 'Blended fresh mango with milk and a touch of vanilla.',
    price: 40.00,
    category: MenuCategory.drink,
  ),
];
