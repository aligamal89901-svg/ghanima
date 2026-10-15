import 'package:flutter/material.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../cart/cart_controller.dart';
import '../../../data/home_repository.dart';
import '../../widgets/offer_card.dart';

class OffersScreen extends StatefulWidget {
  final CartController cart;
  final ValueChanged<String> onShopOffer;

  const OffersScreen({
    super.key,
    required this.cart,
    required this.onShopOffer,
  });

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  final HomeRepository _repository = MockHomeRepository();

  @override
  void initState() {
    super.initState();
    _repository.startAutoRefresh(_onCloudDataChanged);
  }

  @override
  void dispose() {
    _repository.stopAutoRefresh();
    super.dispose();
  }

  void _onCloudDataChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final offers = _repository.getOffers();
    final categories = _repository.getCategories();
    final categoryById = {for (final category in categories) category.id: category};

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          children: [
            const Text(
              'عروض اليوم',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'خصومات حصرية تنتهي قريبًا — اغتنمها قبل فوات الأوان.',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            if (offers.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.local_offer_outlined,
                        size: 56,
                        color: AppColors.divider,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'لا توجد عروض حاليًا',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'أضف عروضًا من تطبيق الإدارة لتظهر هنا فورًا',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final offer in offers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: SizedBox(
                    height: 268,
                    child: OfferCard(
                      offer: offer,
                      category: categoryById[offer.categoryId],
                      onShopTap: () => widget.onShopOffer(offer.categoryId),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}