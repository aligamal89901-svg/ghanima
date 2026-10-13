import 'dart:async';
import 'package:flutter/foundation.dart' hide Category;
import '../../../core/services/supabase_service.dart';
import 'mock_data.dart';
import 'models/category.dart';
import 'models/offer.dart';
import 'models/product.dart';

abstract class HomeRepository {
  List<Category> getCategories();
  List<Product> getProducts();
  List<Offer> getOffers();
  void startAutoRefresh(void Function() callback);
  void stopAutoRefresh();
}

class MockHomeRepository implements HomeRepository {
  Timer? _refreshTimer;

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

  @override
  void startAutoRefresh(void Function() callback) {
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      try {
        final products = await SupabaseService.fetchProducts();
        final offers = await SupabaseService.fetchOffers();
        bool changed = products.length != SupabaseService.cachedProducts.length ||
            offers.length != SupabaseService.cachedOffers.length;
        if (changed) {
          SupabaseService.cachedProducts = products;
          SupabaseService.cachedOffers = offers;
          callback();
        }
      } catch (e) {
        debugPrint('Auto-refresh error: $e');
      }
    });
  }

  @override
  void stopAutoRefresh() {
    _refreshTimer?.cancel();
  }
}
