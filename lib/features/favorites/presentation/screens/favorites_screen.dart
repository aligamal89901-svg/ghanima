import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/auth_service.dart';
import '../../../cart/cart_controller.dart';
import '../../../home/data/home_repository.dart';
import '../../../home/data/models/category.dart';
import '../../../home/data/models/product.dart';
import '../../../home/presentation/screens/product_details_screen.dart';
import '../../favorite_controller.dart';

class FavoritesScreen extends StatelessWidget {
  final FavoriteController favorites;
  final CartController cart;

  FavoritesScreen({
    super.key,
    required this.favorites,
    required this.cart,
  });

  bool _hasImage(Product product) =>
      product.imageUrl != null && product.imageUrl!.startsWith('http');

  @override
  Widget build(BuildContext context) {
    final repository = MockHomeRepository();
    final categories = repository.getCategories();
    final categoryById = {
      for (final category in categories) category.id: category,
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: favorites,
          builder: (context, child) {
            final items = favorites.items;
            return Column(
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
                  child: Row(
                    children: [
                      BackButton(color: AppColors.primary),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text('المفضلة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      ),
                      if (items.isNotEmpty)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                          child: Text('${items.length}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? _buildEmpty(context)
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: items.length,
                          separatorBuilder: (context, index) => SizedBox(height: 12),
                          itemBuilder: (context, index) => _buildRow(
                            context,
                            items[index],
                            categoryById[items[index].categoryId] ?? categories.first,
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
              child: Icon(Icons.favorite_border, size: 44, color: AppColors.primary),
            ),
            SizedBox(height: 16),
            Text('لا توجد منتجات مفضلة بعد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            SizedBox(height: 6),
            Text('اضغط على القلب في أي منتج لحفظه هنا.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
            SizedBox(height: 24),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text('تصفح المنتجات', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, Product product, Category category) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ProductDetailsScreen(
            product: product,
            category: category,
            cart: cart,
            favorites: favorites,
          ),
        ),
      ),
      child: Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [category.color, category.color.withValues(alpha: 0.5)],
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              padding: EdgeInsets.all(6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: _hasImage(product)
                    ? Image.network(
                        product.imageUrl!,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stack) => Icon(category.icon, color: AppColors.primary, size: 28),
                      )
                    : Icon(category.icon, color: AppColors.primary, size: 28),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '${AppConstants.formatMoney(product.price)} • ${product.unit}',
                    style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary),
                  ),
                  SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                      cart.add(product);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.primary,
                            margin: EdgeInsets.fromLTRB(20, 0, 20, 20),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            duration: Duration(milliseconds: 1500),
                            content: Text(
                              'تم إضافة ${product.name} للسلة',
                              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                            ),
                          ),
                        );
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('أضف للسلة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8),
            GestureDetector(
              onTap: () async {
                if (!await SignInGate.require(context, 'المفضلة')) return;
                favorites.toggle(product);
              },
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.favorite, size: 18, color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}