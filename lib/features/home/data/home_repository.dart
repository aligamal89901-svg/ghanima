import '../../../core/services/supabase_service.dart';
import 'mock_data.dart';
import 'models/category.dart';
import 'models/offer.dart';
import 'models/product.dart';

/// مصدر بيانات الصفحة الرئيسية.
/// يقرأ من cache السحابة (يُحمّل عند الإقلاع)،
/// ومع fallback للبيانات التجريبية عند الفراغ.
abstract class HomeRepository {
  List<Category> getCategories();
  List<Product> getProducts();
  List<Offer> getOffers();
}

class MockHomeRepository implements HomeRepository {
  @override
  List<Category> getCategories() => MockData.categories;

  @override
  List<Product> getProducts() => SupabaseService.cachedProducts.isNotEmpty
      ? SupabaseService.cachedProducts
      : MockData.products;

  @override
  List<Offer> getOffers() => SupabaseService.cachedOffers.isNotEmpty
      ? SupabaseService.cachedOffers
      : MockData.offers;
}
