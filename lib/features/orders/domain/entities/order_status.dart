/// API-compatible order lifecycle status.
///
/// Transitions in a linear flow: pending → accepted → preparing → ready → completed.
/// The [cancelled] status is a terminal state that may be set by staff.
enum OrderStatus {
  pending,
  accepted,
  preparing,
  ready,
  completed,
  cancelled;

  static OrderStatus fromApi(String? value) {
    if (value == null) return pending;

    for (final status in values) {
      if (status.name == value.toLowerCase()) return status;
    }

    // Backward-compatible Milestone 1 value.
    if (value.toLowerCase() == 'placed') return pending;
    if (value.toLowerCase() == 'pickedup') return completed;
    return pending;
  }
}

/// Convenience extension on [OrderStatus].
extension OrderStatusLabel on OrderStatus {
  /// Human-readable label shown in the UI.
  String get label {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.accepted:
        return 'Accepted';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready for Pickup';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  /// Step index used by the status stepper (0-based).
  /// Returns -1 for [cancelled] since it is not a linear step.
  int get stepIndex {
    switch (this) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.accepted:
        return 1;
      case OrderStatus.preparing:
        return 2;
      case OrderStatus.ready:
        return 3;
      case OrderStatus.completed:
        return 4;
      case OrderStatus.cancelled:
        return -1;
    }
  }

  /// Whether the order is still active (not completed or cancelled).
  bool get isActive =>
      this != OrderStatus.completed && this != OrderStatus.cancelled;
}
