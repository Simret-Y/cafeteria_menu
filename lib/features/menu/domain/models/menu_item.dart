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
}
