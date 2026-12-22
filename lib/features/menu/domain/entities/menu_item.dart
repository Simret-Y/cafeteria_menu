// TEMPORARY INTEGRATION DEPENDENCY (Member 3 — Tinsae Aysheshim):
// Created so Member 2's customer screens can build and test independently.
// Reconcile or replace with Tinsae's canonical MenuItem Freezed model once
// merged.
import 'package:freezed_annotation/freezed_annotation.dart';

part 'menu_item.freezed.dart';

/// Immutable cafeteria menu item entity.
@freezed
abstract class MenuItem with _$MenuItem {
  const factory MenuItem({
    required String id,
    required String name,
    required String description,
    required double price,
    String? imageUrl,
    String? remoteImageUrl,
    required String category,
    required bool isAvailable,
    @Default(10) int prepTimeMinutes,
  }) = _MenuItem;

  const MenuItem._();

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'description': description,
        'price': price,
        'imageUrl': imageUrl,
        'category': category,
        'isAvailable': isAvailable,
        'preparationTime': prepTimeMinutes,
        'remoteImageUrl': remoteImageUrl,
      };

  factory MenuItem.fromJson(Map<String, dynamic> json, {String? documentId}) {
    return MenuItem(
      id: documentId ?? json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      imageUrl: json['imageUrl'] as String?,
      remoteImageUrl:
          json['remoteImageUrl'] as String? ?? json['image_url'] as String?,
      category: json['category'] as String? ?? 'Uncategorized',
      isAvailable: json['isAvailable'] as bool? ?? true,
      prepTimeMinutes:
          (json['preparationTime'] as num?)?.toInt() ??
          (json['prepTimeMinutes'] as num?)?.toInt() ??
          10,
    );
  }
}
