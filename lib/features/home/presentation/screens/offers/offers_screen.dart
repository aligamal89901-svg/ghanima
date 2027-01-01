import 'package:flutter/material.dart';
import '../../../../../core/services/supabase_service.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/app_drawer_button.dart';
import '../../../../cart/cart_controller.dart';
import '../../../data/home_repository.dart';
import '../../widgets/offer_card.dart';

class OffersScreen extends StatefulWidget {
  final CartController cart;
  final ValueChanged<String> onShopOffer;

  OffersScreen({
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _silentSync());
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
    await SupabaseService.syncAll(full: true);
    _onCloudDataChanged();
  }

  /// مزامنة صامتة بعد أول رسم: العروض تظهر من الكاش فوراً وتتحدث لما يتغير شي.
  Future<void> _silentSync() async {
    final changed = await SupabaseService.syncOffers();
    if (changed && mounted) _onCloudDataChanged();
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
            physics: AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 16, 16, 120),
            children: [
              Container(
                padding: EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const AppDrawerButton(light: true),
                    const SizedBox(width: 12),
                    Expanded(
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
                      child: Icon(Icons.local_offer_outlined, color: Colors.white, size: 26),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
              if (offers.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(
                    child: Column(
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
                          child: Icon(Icons.local_offer_outlined, size: 44, color: AppColors.primary),
                        ),
                        SizedBox(height: 12),
                        Text('لا توجد عروض حاليًا', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        SizedBox(height: 4),
                        Text('نجهّز عروضًا مميزة لك، تابعنا قريبًا.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                )
              else
                for (var i = 0; i < offers.length; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 300 + (i * 60).clamp(0, 300)),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.translate(offset: Offset(0, 16 * (1 - value)), child: child),
                      ),
                      child: AspectRatio(aspectRatio: 1200 / 500, child: OfferCard(
                          offer: offers[i],
                          category: categoryById[offers[i].categoryId],
                          onShopTap: () => widget.onShopOffer(offers[i].categoryId),
                        ),
                      ),
                    ),
                  ),
              SizedBox(height: 6),
              Container(
                padding: EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.local_fire_department_rounded, color: AppColors.primary, size: 24),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('عروض جديدة كل أسبوع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                          SizedBox(height: 3),
                          Text('نضيف عروضًا باستمرار على أصناف مختلفة — تابع هذه الصفحة.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, height: 1.5, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}