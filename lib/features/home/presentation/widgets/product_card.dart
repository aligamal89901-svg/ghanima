import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/product_image.dart';
import '../../../cart/cart_controller.dart';
import '../../../favorites/favorite_controller.dart';
import '../../data/models/category.dart';
import '../../data/models/product.dart';
import '../screens/product_details_screen.dart';
import '../../../../core/utils/format.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final Category category;
  final CartController cart;
  final FavoriteController favorites;
  final ValueChanged<Product>? onAdded;

  ProductCard({
    super.key,
    required this.product,
    required this.category,
    required this.cart,
    required this.favorites,
    this.onAdded,
  });

  @override
  Widget build(BuildContext context) {
    final quantity = cart.quantityOf(product);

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
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        padding: EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ProductImage(
                    url: product.imageUrl,
                    tint: category.color,
                    fallbackIcon: category.icon,
                    radius: 14,
                  ),
                  ListenableBuilder(
                    listenable: favorites,
                    builder: (context, child) {
                      final isFavorite = favorites.isFavorite(product);
                      return Positioned.directional(
                        textDirection: Directionality.of(context),
                        top: 6,
                        end: 6,
                        child: GestureDetector(
                          onTap: () => favorites.toggle(product),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 6, offset: Offset(0, 2)),
                              ],
                            ),
                            child: Icon(
                              isFavorite ? Icons.favorite : Icons.favorite_border,
                              size: 16,
                              color: isFavorite ? AppColors.primary : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 8),
            Text(
              cleanProductName(product.name),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.3),
            ),
            SizedBox(height: 2),
            Text(
              product.unit,
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary),
            ),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: product.price.toMoney(),
                      style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary),
                      children: [
                        TextSpan(
                          text: ' ${AppConstants.currency}',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (product.isOutOfStock) const Text('نفدت الكمية', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFD32F2F))), _AddControl(
                  cart: cart,
                  product: product,
                  quantity: quantity,
                  onAdd: () { if (product.isOutOfStock) { ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(const SnackBar(content: Text('نفدت الكمية — لا يمكن طلب هذا المنتج حالياً', style: TextStyle(fontFamily: AppTextStyles.fontFamily)))); return; } onAdded?.call(product); },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddControl extends StatelessWidget {
  final CartController cart;
  final Product product;
  final int quantity;
  final VoidCallback onAdd;

  const _AddControl({
    required this.cart,
    required this.product,
    required this.quantity,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Duration(milliseconds: 200),
      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
      child: quantity == 0
          ? GestureDetector(
              key: ValueKey('add'),
              onTap: onAdd,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.add, size: 18, color: Colors.white),
              ),
            )
          : Container(
              key: ValueKey('qty_$quantity'),
              padding: EdgeInsetsDirectional.only(start: 6, end: 6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => cart.decrease(product),
                    child: Icon(Icons.remove, size: 16, color: Colors.white),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      '$quantity',
                      style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  GestureDetector(
                    onTap: onAdd,
                    child: Icon(Icons.add, size: 16, color: Colors.white),
                  ),
                ],
              ),
            ),
    );
  }
}