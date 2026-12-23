class OrderLineItem {
  const OrderLineItem({
    required this.menuItemId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
  });

  final String menuItemId;
  final String name;
  final double unitPrice;
  final int quantity;
  final double subtotal;
}
