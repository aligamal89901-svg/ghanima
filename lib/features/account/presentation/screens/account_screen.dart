import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../cart/cart_controller.dart';
import '../../../favorites/favorite_controller.dart';
import '../../../favorites/presentation/screens/favorites_screen.dart';
import '../../../orders/orders_controller.dart';
import '../../../orders/presentation/screens/orders_screen.dart';
import '../../../store_info/presentation/screens/store_info_screen.dart';
import 'about_app_screen.dart';

class AccountScreen extends StatelessWidget {
  final FavoriteController favorites;
  final CartController cart;
  final OrdersController orders;

  AccountScreen({
    super.key,
    required this.favorites,
    required this.cart,
    required this.orders,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('حسابي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              SizedBox(height: 20),
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 16, offset: Offset(0, 6)),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
                      ),
                      child: Icon(Icons.person_outline, color: Colors.white, size: 30),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('مرحبًا بك في ضيافتنا', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                          SizedBox(height: 4),
                          Text('تسوّق كضيف · سجل لاحقًا لحفظ طلباتك', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white.withValues(alpha: 0.7))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ListenableBuilder(
                      listenable: orders,
                      builder: (context, child) => _StatCard(
                        icon: Icons.receipt_long_outlined,
                        label: 'طلباتي',
                        value: '${orders.count}',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => OrdersScreen(orders: orders)),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: favorites,
                      builder: (context, child) => _StatCard(
                        icon: Icons.favorite_outline,
                        label: 'المفضلة',
                        value: '${favorites.count}',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => FavoritesScreen(favorites: favorites, cart: cart),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),
              _SectionTitle('المظهر'),
              ListenableBuilder(
                listenable: ThemeController.instance,
                builder: (context, child) {
                  final dark = ThemeController.instance.isDark;
                  return GestureDetector(
                    onTap: () {
                      final box = context.findRenderObject() as RenderBox?;
                      final origin = box == null
                          ? null
                          : box.localToGlobal(box.size.center(Offset.zero));
                      ThemeController.instance.toggleWithReveal(context, origin: origin);
                    },
                    child: Container(
                      margin: EdgeInsets.only(bottom: 10),
                      padding: EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(dark ? Icons.dark_mode : Icons.light_mode, size: 18, color: AppColors.primary),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('الوضع الليلي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                SizedBox(height: 2),
                                Text(dark ? 'مفعّل — مريح للعين ليلاً' : 'معطّل — المظهر النهاري', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          Switch(
                            value: dark,
                            activeThumbColor: AppColors.primary,
                            onChanged: (_) {
                              final box = context.findRenderObject() as RenderBox?;
                              final origin = box == null
                                  ? null
                                  : box.localToGlobal(box.size.center(Offset.zero));
                              ThemeController.instance.toggleWithReveal(context, origin: origin);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              SizedBox(height: 12),
              _SectionTitle('المتجر'),
              _MenuTile(
                icon: Icons.storefront_outlined,
                label: 'معلومات المتجر',
                note: 'القطن',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => StoreInfoScreen()),
                ),
              ),
              _MenuTile(icon: Icons.language_outlined, label: 'اللغة', note: 'العربية'),
              _MenuTile(icon: Icons.help_outline, label: 'المساعدة والدعم'),
              SizedBox(height: 12),
              _SectionTitle('التطبيق'),
              _MenuTile(
                icon: Icons.info_outline,
                label: 'عن التطبيق',
                note: 'v${AppConstants.appVersion}',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => AboutAppScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _StatCard({required this.icon, required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 19, color: AppColors.primary),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                  Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? note;
  final VoidCallback? onTap;

  const _MenuTile({required this.icon, required this.label, this.note, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 10),
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            ),
            if (note != null)
              Text(note!, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
            SizedBox(width: 6),
            Icon(Icons.chevron_left, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}