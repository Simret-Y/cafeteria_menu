import 'package:cafeteria_app/core/network/api_client.dart';

import '../../domain/entities/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';

class ApiMenuRepository implements MenuRepository {
  const ApiMenuRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<MenuItem>> fetchMenuItems() async {
    final response = await _apiClient.getJson('menu');
    if (response is! Map<String, dynamic>) {
      throw const MenuResponseException(
        'The menu response must be a JSON object.',
      );
    }

    final rawItems = response['items'];
    if (rawItems is! List) {
      throw const MenuResponseException(
        'The menu response must contain an items array.',
      );
    }

    return List.unmodifiable(rawItems.map(_parseMenuItem));
  }

  @override
  Future<void> updateAvailability(String itemId, bool isAvailable) async {
    throw UnsupportedError(
      'FastAPI menu availability updates are not exposed by this client.',
    );
  }

  MenuItem _parseMenuItem(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const MenuResponseException('Each menu item must be an object.');
    }

    final id = _required<String>(value, 'id');
    final name = _required<String>(value, 'name');
    final description = _required<String>(value, 'description');
    final rawPrice = value['price'];
    if (rawPrice is! num) {
      throw const MenuResponseException('Menu item price must be a number.');
    }
    final category = _required<String>(value, 'category');
    final isAvailable = _required<bool>(value, 'isAvailable');
    final preparationTime = _required<int>(value, 'preparationTime');
    final rawImageUrl = value['imageUrl'];
    if (rawImageUrl != null && rawImageUrl is! String) {
      throw const MenuResponseException(
        'Menu item imageUrl must be a string or null.',
      );
    }

    final imageUrl = rawImageUrl as String?;
    final imageUri = imageUrl == null ? null : Uri.tryParse(imageUrl);
    final isHttpImageUrl =
        imageUri != null &&
        imageUri.hasAuthority &&
        (imageUri.scheme == 'http' || imageUri.scheme == 'https');

    return MenuItem(
      id: id,
      name: name,
      description: description,
      price: rawPrice.toDouble(),
      imageUrl: isHttpImageUrl ? imageUrl : (imageUrl ?? ''),
      category: category,
      isAvailable: isAvailable,
      prepTimeMinutes: preparationTime,
    );
  }

  T _required<T>(Map<String, dynamic> item, String key) {
    final value = item[key];
    if (value is! T) {
      throw MenuResponseException('Menu item field "$key" is invalid.');
    }
    return value;
  }
}

class MenuResponseException implements Exception {
  const MenuResponseException(this.message);

  final String message;

  @override
  String toString() => message;
}
