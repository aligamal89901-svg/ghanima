import 'package:flutter/material.dart';
import '../../../../../core/services/supabase_service.dart';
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

  Future<void> _refreshNow() async {
    try {
      final offers = await SupabaseService.fetchOffers();
      SupabaseService.cachedOffers = offers;
      SupabaseService.homeLoaded = true;
      _onCloudDataChanged();
    } catch (e) {
      debugPrint('Offers refresh error: $e');
    }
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
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refreshNow,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('عروض اليوم', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
                          SizedBox(height: 4),
                          Text('خصومات حصرية تنتهي قريبًا — اغتنمها قبل فوات الأوان.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white70, height: 1.5)),
                        ],
                      ),
                    ),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                      child: const Icon(Icons.local_offer_outlined, color: Colors.white, size: 26),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (offers.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: Center(
                    child: Column(
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
                          child: const Icon(Icons.local_offer_outlined, size: 44, color: AppColors.primary),
                        ),
                        const SizedBox(height: 12),
                        const Text('لا توجد عروض حاليًا', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        const SizedBox(height: 4),
                        const Text('نجهّز عروضًا مميزة لك، تابعنا قريبًا.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                )
              else
                for (var i = 0; i < offers.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 300 + (i * 60).clamp(0, 300)),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.translate(offset: Offset(0, 16 * (1 - value)), child: child),
                      ),
                      child: SizedBox(
                        height: 168,
                        child: OfferCard(
                          offer: offers[i],
                          category: categoryById[offers[i].categoryId],
                          onShopTap: () => widget.onShopOffer(offers[i].categoryId),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}