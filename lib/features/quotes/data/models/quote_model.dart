class QuoteItem {
  final String productId;
  final String name;
  final String unit;
  final double price;
  final int quantity;

  const QuoteItem({
    required this.productId,
    required this.name,
    required this.unit,
    required this.price,
    required this.quantity,
  });

  double get lineTotal => price * quantity;

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'name': name,
        'unit': unit,
        'price': price,
        'quantity': quantity,
      };

  factory QuoteItem.fromJson(Map<String, dynamic> json) => QuoteItem(
        productId: (json['product_id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        unit: (json['unit'] as String?) ?? '',
        price: (json['price'] as num?)?.toDouble() ?? 0,
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      );
}

class QuoteModel {
  final String id;
  final int number;
  final DateTime createdAt;
  final DateTime validUntil;
  final List<QuoteItem> items;
  final double discountPercent;
  final String? note;

  const QuoteModel({
    required this.id,
    required this.number,
    required this.createdAt,
    required this.validUntil,
    required this.items,
    this.discountPercent = 0,
    this.note,
  });

  String get numberLabel => 'Q-$number';

  double get subtotal =>
      items.fold(0, (sum, item) => sum + item.lineTotal);

  double get discountAmount => subtotal * (discountPercent / 100);

  double get total => subtotal - discountAmount;

  bool get isExpired => DateTime.now().isAfter(validUntil);

  Map<String, dynamic> toRow() => {
        'id': id,
        'number': number,
        'created_at': createdAt.toIso8601String(),
        'valid_until': validUntil.toIso8601String(),
        'items': [for (final item in items) item.toJson()],
        'discount_percent': discountPercent,
        'note': note,
      };

  factory QuoteModel.fromRow(Map<String, dynamic> row) {
    final rawItems = row['items'];
    final list = rawItems is List ? rawItems : const [];
    return QuoteModel(
      id: row['id'] as String,
      number: (row['number'] as num).toInt(),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      validUntil: DateTime.parse(row['valid_until'] as String).toLocal(),
      items: [
        for (final e in list)
          QuoteItem.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
      discountPercent: (row['discount_percent'] as num?)?.toDouble() ?? 0,
      note: row['note'] as String?,
    );
  }
}