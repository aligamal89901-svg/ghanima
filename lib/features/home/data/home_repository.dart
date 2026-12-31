import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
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
  String _signature = '';

  @override
  List<Category> getCategories() { final names = <String>{}; for (final p in getProducts()) { final n = p.categoryId.trim(); if (n.isNotEmpty) names.add(n); } if (names.isEmpty) return MockData.categories; final sorted = names.toList()..sort(); return sorted.map((n) { Category? m; for (final c in MockData.categories) { if (c.name == n) { m = c; break; } } return Category(id: n, name: n, icon: m?.icon ?? Icons.category, color: m?.color ?? AppColors.primary); }).toList(); }

  @override
  List<Product> getProducts() => SupabaseService.homeLoaded
      ? SupabaseService.cachedProducts
      : MockData.products;

  @override
  List<Offer> getOffers() => SupabaseService.homeLoaded
      ? SupabaseService.cachedOffers
      : MockData.offers;

  String _currentSignature() {
    final p = SupabaseService.cachedProducts
        .map((e) => '${e.id}:${e.name}:${e.price}:${e.imageUrl}:${e.categoryId}')
        .join('|');
    final o = SupabaseService.cachedOffers
        .map((e) => '${e.id}:${e.title}:${e.discountPercent}:${e.imageUrl}:${e.endAt}')
        .join('|');
    return '$p#$o';
  }

  @override
  void startAutoRefresh(void Function() callback) {
    _signature = _currentSignature();
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(Duration(seconds: 60), (_) async {
      try {
        final products = await SupabaseService.fetchProducts();
        final offers = await SupabaseService.fetchOffers();
        SupabaseService.cachedProducts = products;
        SupabaseService.cachedOffers = offers;
        SupabaseService.homeLoaded = true;
        final newSignature = _currentSignature();
        if (newSignature != _signature) {
          _signature = newSignature;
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
    _refreshTimer = null;
  }
}
