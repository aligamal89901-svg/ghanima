class Product {
  final String id;
  final String name;
  final double price;
  final String unit;
  final String categoryId;
  final String description;
  final String? imageUrl;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    this.unit = '',
    required this.categoryId,
    required this.description,
    this.imageUrl,
  });
}
