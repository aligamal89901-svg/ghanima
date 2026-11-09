class ChatMessage {
  final String id;
  final String deliveryId;
  final String senderType;
  final String senderName;
  final String text;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.deliveryId,
    required this.senderType,
    required this.senderName,
    required this.text,
    required this.createdAt,
  });

  factory ChatMessage.fromRow(Map<String, dynamic> row) {
    return ChatMessage(
      id: row['id'] as String,
      deliveryId: row['delivery_id'] as String,
      senderType: (row['sender_type'] as String?) ?? 'customer',
      senderName: (row['sender_name'] as String?) ?? '',
      text: (row['message'] as String?) ?? '',
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }

  String get timeLabel {
    final h = createdAt.hour.toString().padLeft(2, '0');
    final m = createdAt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}