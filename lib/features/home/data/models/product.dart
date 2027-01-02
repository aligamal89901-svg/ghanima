class Product {
  final String id;
  final String name;
  final double price;
  final String unit;
  final String categoryId;
  final String description;
  final String? imageUrl; final bool isOutOfStock;

  /// صور إضافية للمنتج (روابط) — الغلاف يبقى imageUrl.
  final List<String> images;

  /// فيديوهات المنتج (روابط).
  final List<String> videos;

  Product({
    required this.id,
    required this.name,
    required this.price,
    this.unit = '',
    required this.categoryId,
    required this.description,
    this.imageUrl, this.isOutOfStock = false,
    this.images = const <String>[], this.videos = const <String>[],
  });
}