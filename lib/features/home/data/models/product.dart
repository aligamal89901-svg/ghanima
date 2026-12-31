class Product {
  final String id;
  final String name;
  final double price;
  final String unit;
  final String categoryId;
  final String categoryName;
  final String description;
  final String? imageUrl; final bool isOutOfStock;

  Product({
    required this.id,
    required this.name,
    required this.price,
    this.unit = '',
    required this.categoryId,
    this.categoryName = '',
    required this.description,
    this.imageUrl, this.isOutOfStock = false,
  });
}