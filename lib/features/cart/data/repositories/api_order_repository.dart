import 'package:cafeteria_app/core/network/api_client.dart';

import '../../domain/entities/cart_item.dart';
import '../../domain/entities/checkout_order.dart';
import '../../domain/entities/order_line_item.dart';
import '../../domain/repositories/order_repository.dart' as checkout;
import '../../../orders/domain/entities/order_status.dart';
import '../../../orders/domain/repositories/order_repository.dart'
    as management;

class ApiOrderRepository
    implements checkout.OrderRepository, management.OrderManagementRepository {
  const ApiOrderRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<CheckoutOrder> submitOrder({
    required List<CartItem> items,
    required String customerName,
    required String phoneNumber,
    required String pickupNote,
    required PaymentMethod paymentMethod,
  }) async {
    final requestBody = {
      'items': [
        for (final item in items)
          {'menuItemId': item.menuItem.id, 'quantity': item.quantity},
      ],
      'customerName': customerName,
      'phoneNumber': phoneNumber,
      'pickupNote': pickupNote,
      'paymentMethod': paymentMethod.name,
    };

    late final Object? response;
    try {
      response = await _apiClient.postJson(
        'orders',
        requestBody,
        requiresAuth: true,
      );
    } on ApiException catch (error) {
      throw checkout.OrderSubmissionException(
        _messageForApiException(error),
        statusCode: error.statusCode,
      );
    }

    try {
      return _parseOrder(response);
    } on FormatException catch (error) {
      throw checkout.OrderSubmissionException(
        'The cafeteria service returned an invalid order response: $error',
      );
    }
  }

  @override
  Future<List<CheckoutOrder>> getOrders() {
    return _withOrderErrors(() async {
      final response = await _apiClient.getJson('orders', requiresAuth: true);
      final json = _object(response, 'Order list response');
      final rawItems = json['items'];
      if (rawItems is! List) {
        throw const FormatException(
          'Order list response must contain an items array.',
        );
      }
      return List.unmodifiable(rawItems.map(_parseOrder));
    });
  }

  @override
  Future<CheckoutOrder> getOrderById(String id) {
    return _withOrderErrors(() async {
      final response = await _apiClient.getJson(
        'orders/${Uri.encodeComponent(id)}',
        requiresAuth: true,
      );
      return _parseOrder(response);
    });
  }

  @override
  Future<CheckoutOrder> updateStatus(String id, OrderStatus status) {
    return _withOrderErrors(() async {
      final response = await _apiClient.patchJson(
        'orders/${Uri.encodeComponent(id)}/status',
        {'status': status.apiValue},
        requiresAuth: true,
      );
      return _parseOrder(response);
    });
  }

  Future<T> _withOrderErrors<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on ApiException catch (error) {
      throw management.OrderManagementException(
        _messageForOrderApiException(error),
        statusCode: error.statusCode,
      );
    } on FormatException catch (error) {
      throw management.OrderManagementException(
        'The cafeteria service returned an invalid order response: $error',
      );
    }
  }

  CheckoutOrder _parseOrder(Object? value) {
    final json = _object(value, 'Order response');
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Order response items must be a list.');
    }
    final orderStatus = _required<String>(json, 'status');
    OrderStatus.fromApi(orderStatus);

    final rawPaymentMethod = json['paymentMethod'];
    PaymentMethod? paymentMethod;
    if (rawPaymentMethod != null) {
      if (rawPaymentMethod is! String) {
        throw const FormatException('Order paymentMethod must be a string.');
      }
      paymentMethod = _parsePaymentMethod(rawPaymentMethod);
    }

    return CheckoutOrder(
      orderId: _required<String>(json, 'id'),
      userId: _required<String>(json, 'userId'),
      customerName: _optionalString(json, 'customerName'),
      phoneNumber: _optionalString(json, 'phoneNumber'),
      pickupNote: _optionalString(json, 'pickupNote'),
      paymentMethod: paymentMethod,
      items: [for (final item in rawItems) _parseOrderItem(item)],
      totalPrice: _required<num>(json, 'totalAmount').toDouble(),
      status: orderStatus,
      estimatedWaitMinutes: _required<int>(json, 'estimatedWaitMinutes'),
      pickupToken: _required<String>(json, 'pickupToken'),
      createdAt: _parseDateTime(json, 'createdAt'),
      updatedAt: _parseDateTime(json, 'updatedAt'),
    );
  }

  OrderLineItem _parseOrderItem(Object? value) {
    final json = _object(value, 'Order item');
    return OrderLineItem(
      menuItemId: _required<String>(json, 'menuItemId'),
      name: _required<String>(json, 'name'),
      unitPrice: _required<num>(json, 'unitPrice').toDouble(),
      quantity: _required<int>(json, 'quantity'),
      subtotal: _required<num>(json, 'subtotal').toDouble(),
    );
  }

  Map<String, dynamic> _object(Object? value, String label) {
    if (value is! Map<String, dynamic>) {
      throw FormatException('$label must be a JSON object.');
    }
    return value;
  }

  T _required<T>(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! T) {
      throw FormatException('Order field "$key" is invalid.');
    }
    return value;
  }

  String? _optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('Order field "$key" must be a string or null.');
    }
    return value;
  }

  DateTime _parseDateTime(Map<String, dynamic> json, String key) {
    final value = _required<String>(json, key);
    try {
      return DateTime.parse(value);
    } on FormatException {
      throw FormatException('Order field "$key" is not a valid ISO 8601 date.');
    }
  }

  PaymentMethod _parsePaymentMethod(String value) {
    for (final method in PaymentMethod.values) {
      if (method.name == value) return method;
    }
    throw const FormatException('Order paymentMethod is not supported.');
  }

  String _messageForApiException(ApiException error) {
    switch (error.statusCode) {
      case 401:
        return 'Your session has expired. Sign in again to place your order.';
      case 403:
        return 'Your account is not authorized to place this order.';
      case 404:
        return 'A menu item in this order no longer exists. Refresh the menu and review your cart.';
      case 409:
        return 'One or more items are no longer available. Update your cart and try again.';
      case 422:
        return 'The order details were rejected. Please review your cart and try again.';
      case final statusCode? when statusCode >= 500:
        return 'The cafeteria service is temporarily unavailable. Please try again.';
    }

    return switch (error.kind) {
      ApiExceptionKind.network || ApiExceptionKind.timeout => 'Could not reach the cafeteria service. Check your connection and try again.',
      ApiExceptionKind.invalidJson => 'The cafeteria service returned an unreadable response. Please check with staff before retrying.',
      ApiExceptionKind.authentication =>
        'Your session has expired. Sign in again to place your order.',
      ApiExceptionKind.http =>
        'The order could not be submitted. Please try again.',
      ApiExceptionKind.unknown =>
        'An unexpected error occurred while submitting your order.',
    };
  }

  String _messageForOrderApiException(ApiException error) {
    switch (error.statusCode) {
      case 401:
        return 'Your session has expired. Sign in again to view or update orders.';
      case 403:
        return 'Your account is not authorized to perform this order action.';
      case 404:
        return 'The requested order could not be found.';
      case 422:
        return 'The order status was rejected. Refresh the order and try again.';
      case final statusCode? when statusCode >= 500:
        return 'The cafeteria service is temporarily unavailable. Please try again.';
    }

    return switch (error.kind) {
      ApiExceptionKind.network || ApiExceptionKind.timeout => 'Could not reach the cafeteria service. Check your connection and try again.',
      ApiExceptionKind.invalidJson =>
        'The cafeteria service returned an unreadable response.',
      ApiExceptionKind.authentication =>
        'Your session has expired. Sign in again to view or update orders.',
      ApiExceptionKind.http =>
        'The order request failed. Please refresh and try again.',
      ApiExceptionKind.unknown => 'An unexpected error occurred while communicating with the cafeteria service.',
    };
  }
}
