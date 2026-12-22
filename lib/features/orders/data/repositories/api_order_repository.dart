import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/order.dart';
import '../../domain/models/order_item.dart';
import '../../domain/repositories/order_repository.dart';

class ApiOrderRepository implements OrderRepository {
  ApiOrderRepository({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, dynamic> _decodeObject(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('API request failed (${response.statusCode})');
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  @override
  Future<List<Order>> getAllOrders() async {
    final response = await _client.get(_uri('/orders'));
    if (response.statusCode != 200) {
      throw Exception('Failed to load orders (${response.statusCode})');
    }
    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      return Order.fromMap(map['id'] as String? ?? '', map);
    }).toList();
  }

  @override
  Future<Order?> getOrderById(String id) async {
    final response = await _client.get(_uri('/orders/$id'));
    if (response.statusCode == 404) return null;
    final map = _decodeObject(response);
    return Order.fromMap(map['id'] as String? ?? id, map);
  }

  @override
  Future<Order> createOrder({
    required String customerName,
    required List<OrderItem> items,
    int estimatedWaitMinutes = 10,
  }) async {
    final response = await _client.post(
      _uri('/orders'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'customerName': customerName,
        'items': items.map((item) => item.toMap()).toList(),
        'estimatedWaitMinutes': estimatedWaitMinutes,
      }),
    );
    final map = _decodeObject(response);
    return Order.fromMap(map['id'] as String? ?? '', map);
  }

  @override
  Future<Order> updateOrderStatus(String orderId, OrderStatus status) async {
    final response = await _client.patch(
      _uri('/orders/$orderId/status'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'status': status.name}),
    );
    final map = _decodeObject(response);
    return Order.fromMap(map['id'] as String? ?? orderId, map);
  }

  @override
  Stream<List<Order>> watchAllOrders() async* {
    yield await getAllOrders();
  }

  @override
  Stream<Order?> watchOrderById(String id) async* {
    yield await getOrderById(id);
  }
}
