import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';

class ApiMenuRepository implements MenuRepository {
  ApiMenuRepository({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  @override
  Future<List<MenuItem>> getAll() async {
    final response = await _client.get(_uri('/menu'));
    if (response.statusCode != 200) {
      throw Exception('Failed to load menu (${response.statusCode})');
    }
    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      return MenuItem.fromFirestore(map['id'] as String? ?? '', map);
    }).toList();
  }

  @override
  Future<MenuItem?> getById(String id) async {
    final response = await _client.get(_uri('/menu/$id'));
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw Exception('Failed to load menu item (${response.statusCode})');
    }
    final map = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    return MenuItem.fromFirestore(map['id'] as String? ?? id, map);
  }

  @override
  Future<List<MenuItem>> getByCategory(MenuCategory category) async {
    final response =
        await _client.get(_uri('/menu?category=${category.name}'));
    if (response.statusCode != 200) {
      throw Exception('Failed to load menu (${response.statusCode})');
    }
    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      return MenuItem.fromFirestore(map['id'] as String? ?? '', map);
    }).where((item) => item.category == category).toList();
  }

  @override
  Future<void> updateAvailability(String id, bool isAvailable) async {
    final response = await _client.patch(
      _uri('/menu/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'isAvailable': isAvailable}),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to update availability (${response.statusCode})');
    }
  }

  @override
  Stream<List<MenuItem>> watchAll() async* {
    yield await getAll();
  }
}
