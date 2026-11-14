import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../cart/cart_controller.dart';
import '../../../favorites/favorite_controller.dart';
import '../../data/models/category.dart';
import '../../data/models/product.dart';

class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  final Category category;
  final CartController cart;
  final FavoriteController favorites;

  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.category,
    required this.cart,
    required this.favorites,
  });

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _entranceController;
  int _quantity = 1;
  bool _justAdded = false;
  Timer? _resetTimer;

  bool get _hasImage =>
      widget.product.imageUrl != null &&
      widget.product.imageUrl!.startsWith('http');

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _entranceController.forward();
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _entranceController.dispose();
    super.dispose();
  }

  void _addToCart() {
    widget.cart.addQuantity(widget.product, _quantity);
    setState(() {
      _justAdded = true;
      _quantity = 1;
    });
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() => _justAdded = false);
      }
    });
  }

  Animation<double> _phase(double start, double end) {
    return CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inCart = widget.cart.quantityOf(widget.product);
    final total = widget.product.price * _quantity;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHero(),
                    const SizedBox(height: 20),
                    _buildInfo(),
                    if (inCart > 0) ...[
                      const SizedBox(height: 16),
                      _buildInCartNote(inCart),
                    ],
                  ],
                ),
              ),
            ),
            _buildBottomBar(total),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
      child: Row(
        children: [
          const BackButton(color: AppColors.primary),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              widget.category.name,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: widget.category.color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.category.icon, size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  widget.category.name,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    final animation = _phase(0.0, 0.6);
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 220, maxHeight: 460),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  widget.category.color,
                  widget.category.color.withValues(alpha: 0.45),
                ],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
            ),
            padding: const EdgeInsets.all(14),
            child: _hasImage
                ? Image.network(
                    widget.product.imageUrl!,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return SizedBox(
                        height: 220,
                        child: Center(
                          child: Icon(widget.category.icon, size: 72, color: AppColors.primary),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stack) {
                      return SizedBox(
                        height: 220,
                        child: Center(
                          child: Icon(widget.category.icon, size: 72, color: AppColors.primary),
                        ),
                      );
                    },
                  )
                : SizedBox(
                    height: 220,
                    child: Center(
                      child: Icon(widget.category.icon, size: 72, color: AppColors.primary),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfo() {
    final animation = _phase(0.25, 0.8);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
            .animate(animation),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    widget.product.name,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.3,
                    ),
                  ),
                ),
                ListenableBuilder(
                  listenable: widget.favorites,
                  builder: (context, child) {
                    final isFavorite = widget.favorites.isFavorite(widget.product);
                    return GestureDetector(
                      onTap: () => widget.favorites.toggle(widget.product),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isFavorite
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isFavorite ? AppColors.primary : AppColors.divider,
                          ),
                        ),
                        child: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          size: 20,
                          color: isFavorite ? AppColors.primary : AppColors.textSecondary,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              widget.product.unit,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  const Icon(Icons.payments_outlined, size: 20, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Text.rich(
                    TextSpan(
                      text: widget.product.price.toStringAsFixed(2),
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                      children: [
                        TextSpan(
                          text: ' ${AppConstants.currency}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (widget.product.description.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الوصف',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.product.description,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        height: 1.7,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInCartNote(int count) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.shopping_cart_outlined, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            'لديك $count من هذا المنتج في السلة',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(double total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildStepper(),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: GestureDetector(
                key: ValueKey(_justAdded),
                onTap: _justAdded ? null : _addToCart,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _justAdded
                          ? [AppColors.primaryDark, AppColors.primaryDark]
                          : [AppColors.primary, AppColors.primaryDark],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _justAdded
                        ? 'تمت الإضافة ✓'
                        : 'أضف للسلة • ${total.toStringAsFixed(2)} ${AppConstants.currency}',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepper() {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: Icons.remove,
            onTap: _quantity > 1 ? () => setState(() => _quantity -= 1) : null,
          ),
          SizedBox(
            width: 32,
            child: Text(
              '$_quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.add,
            onTap: () => setState(() => _quantity += 1),
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StepperButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 52,
        child: Icon(
          icon,
          size: 18,
          color: onTap == null ? AppColors.divider : AppColors.primary,
        ),
      ),
    );
  }
}