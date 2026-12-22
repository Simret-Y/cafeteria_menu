import 'package:freezed_annotation/freezed_annotation.dart';

part 'menu_item.freezed.dart';

/// Categories a menu item can belong to.
enum MenuCategory {
  breakfast,
  lunch,
  snack,
  drink,
}

/// Represents a single item available on the cafeteria menu.
@freezed
abstract class MenuItem with _$MenuItem {
  const factory MenuItem({
    required String id,
    required String name,
    required String description,
    required double price,
    required MenuCategory category,
    @Default(true) bool isAvailable,
    String? imageUrl,
  }) = _MenuItem;

  const MenuItem._();

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'description': description,
        'price': price,
        'category': category.name,
        'isAvailable': isAvailable,
        'imageUrl': imageUrl,
      };

  factory MenuItem.fromFirestore(String id, Map<String, dynamic> data) {
    return MenuItem(
      id: id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      category: MenuCategory.values.firstWhere(
        (category) => category.name == data['category'],
        orElse: () => MenuCategory.snack,
      ),
      isAvailable: data['isAvailable'] as bool? ?? true,
      imageUrl: data['imageUrl'] as String?,
    );
  }
}
