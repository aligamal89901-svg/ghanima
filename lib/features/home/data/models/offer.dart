import 'package:flutter/material.dart';

class Offer {
  final String id;
  final String title;
  final String subtitle;
  final String badge;
  final int discountPercent;
  final String categoryId;
  final String productId;
  final Color colorStart;
  final Color colorEnd;
  final DateTime endAt;
  final String? imageUrl;
  final String cardType;
  final int branchId;

  Offer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.discountPercent,
    required this.categoryId,
    this.productId = '',
    required this.colorStart,
    required this.colorEnd,
    required this.endAt,
    this.imageUrl,
    this.cardType = 'text',
    this.branchId = 1,
  });

  bool get isImageCard => cardType == 'image' && imageUrl != null && imageUrl!.trim().isNotEmpty;
}
