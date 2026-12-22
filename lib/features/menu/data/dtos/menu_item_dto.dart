import '../../domain/entities/menu_item.dart';

/// Data transfer object matching Simret's FastAPI Menu API contract.
class MenuItemDto {
  const MenuItemDto({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.isAvailable,
    required this.preparationTime,
  });

  factory MenuItemDto.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final description = json['description'];
    final price = json['price'];
    final imageUrl = json['imageUrl'];
    final category = json['category'];
    final isAvailable = json['isAvailable'];
    final preparationTime = json['preparationTime'];

    if (id is! String || id.isEmpty) {
      throw const FormatException('Menu item "id" must be a non-empty string.');
    }
    if (name is! String || name.isEmpty) {
      throw const FormatException(
        'Menu item "name" must be a non-empty string.',
      );
    }
    if (description is! String) {
      throw const FormatException('Menu item "description" must be a string.');
    }
    if (price is! num) {
      throw const FormatException('Menu item "price" must be a number.');
    }
    if (imageUrl != null && imageUrl is! String) {
      throw const FormatException(
        'Menu item "imageUrl" must be a string or null.',
      );
    }
    if (category is! String || category.isEmpty) {
      throw const FormatException(
        'Menu item "category" must be a non-empty string.',
      );
    }
    if (isAvailable is! bool) {
      throw const FormatException('Menu item "isAvailable" must be a boolean.');
    }
    if (preparationTime is! int) {
      throw const FormatException(
        'Menu item "preparationTime" must be an integer (minutes).',
      );
    }

    return MenuItemDto(
      id: id,
      name: name,
      description: description,
      price: price.toDouble(),
      imageUrl: imageUrl as String?,
      category: category,
      isAvailable: isAvailable,
      preparationTime: preparationTime,
    );
  }

  final String id;
  final String name;
  final String description;
  final double price;

  /// Nullable HTTP(S) image URL returned by FastAPI.
  final String? imageUrl;
  final String category;
  final bool isAvailable;

  /// Preparation duration in minutes from FastAPI (`preparationTime`).
  final int preparationTime;

  /// Maps this DTO to the existing temporary [MenuItem] entity.
  ///
  /// TEMPORARY COMPATIBILITY WORKAROUND:
  /// `imageUrl ?? ''` is only used because the existing temporary `MenuItem`
  /// stub declares `imageUrl` as non-nullable `String`. Preserve nullable
  /// `String? imageUrl` when integrating Tinsae's canonical `MenuItem` model.
  MenuItem toDomain() => MenuItem(
    id: id,
    name: name,
    description: description,
    price: price,
    imageUrl: imageUrl ?? '',
    category: category,
    isAvailable: isAvailable,
    prepTimeMinutes: preparationTime,
  );
}
