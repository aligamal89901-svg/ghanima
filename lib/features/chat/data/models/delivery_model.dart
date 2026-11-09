class Delivery {
  final String id;
  final String orderId;
  final String driverId;
  final String status;
  final bool chatEnabled;

  Delivery({
    required this.id,
    required this.orderId,
    required this.driverId,
    required this.status,
    required this.chatEnabled,
  });

  factory Delivery.fromRow(Map<String, dynamic> row) {
    return Delivery(
      id: row['id'] as String,
      orderId: row['order_id'] as String,
      driverId: row['driver_id'] as String,
      status: (row['status'] as String?) ?? 'pending',
      chatEnabled: (row['chat_enabled'] as bool?) ?? false,
    );
  }

  bool get ended => status == 'delivered' || status == 'cancelled';
}