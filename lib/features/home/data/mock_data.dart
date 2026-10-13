import 'package:flutter/material.dart';
import 'models/category.dart';
import 'models/offer.dart';
import 'models/product.dart';

class MockData {
  static const List<Category> categories = [
    Category(id: 'general', name: 'عام', icon: Icons.apps_outlined, color: Color(0xFFF0F0F0)),
    Category(id: 'veg', name: 'خضار وفواكه', icon: Icons.eco_outlined, color: Color(0xFFFCE4EC)),
    Category(id: 'bakery', name: 'مخبوزات', icon: Icons.bakery_dining_outlined, color: Color(0xFFF7EBDD)),
    Category(id: 'drinks', name: 'مشروبات', icon: Icons.local_drink_outlined, color: Color(0xFFE3F0F5)),
    Category(id: 'dairy', name: 'ألبان وأجبان', icon: Icons.breakfast_dining_outlined, color: Color(0xFFFDF6E3)),
    Category(id: 'cleaning', name: 'منظفات', icon: Icons.cleaning_services_outlined, color: Color(0xFFEDEBF7)),
  ];

  static const List<Product> products = [];
  static final List<Offer> offers = [];
}