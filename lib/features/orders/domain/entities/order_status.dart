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

    if (value.toLowerCase() == 'placed') return pending;
    if (value.toLowerCase() == 'pickedup') return completed;
    return pending;
  }

  String get label => switch (this) {
    pending => 'Pending',
    accepted => 'Accepted',
    preparing => 'Preparing',
    ready => 'Ready for Pickup',
    completed => 'Completed',
    cancelled => 'Cancelled',
  };

  int get stepIndex => switch (this) {
    pending => 0,
    accepted => 1,
    preparing => 2,
    ready => 3,
    completed => 4,
    cancelled => -1,
  };

  bool get isActive =>
      this != OrderStatus.completed && this != OrderStatus.cancelled;

  bool canTransitionTo(OrderStatus next) {
    if (next == cancelled) {
      return this == pending ||
          this == accepted ||
          this == preparing ||
          this == ready;
    }
    if (this == pending) return next == accepted;
    if (this == accepted) return next == preparing;
    if (this == preparing) return next == ready;
    if (this == ready) return next == completed;
    return false;
  }
}
