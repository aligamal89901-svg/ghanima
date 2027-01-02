import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/widgets/product_image.dart';
import '../../../cart/cart_controller.dart';
import '../../../favorites/favorite_controller.dart';
import '../../data/models/category.dart';
import '../../data/models/product.dart';
import '../../../../core/widgets/app_toast.dart';

class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  final Category category;
  final CartController cart;
  final FavoriteController favorites;

  ProductDetailsScreen({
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
  final PageController _heroController = PageController();
  int _heroPage = 0;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 600),
    );
    _entranceController.forward();
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _heroController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  void _addToCart() { if (widget.product.isOutOfStock) { AppToast.show(context, 'نفدت الكمية — لا يمكن طلب هذا المنتج حالياً',
        kind: ToastKind.error, bottomInset: 100); return; }
    widget.cart.addQuantity(widget.product, _quantity);
    setState(() {
      _justAdded = true;
      _quantity = 1;
    });
    _resetTimer?.cancel();
    _resetTimer = Timer(Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() => _justAdded = false);
      }
    });
  }

  List<String> get _gallery {
    final list = <String>[];
    final cover = widget.product.imageUrl;
    if (cover != null && cover.trim().isNotEmpty) list.add(cover.trim());
    list.addAll(widget.product.images);
    return list;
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
                padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHero(),
                    SizedBox(height: 20),
                    _buildInfo(),
                    _buildVideos(),
                    if (inCart > 0) ...[
                      SizedBox(height: 16),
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
      padding: EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
      child: Row(
        children: [
          BackButton(color: AppColors.primary),
          SizedBox(width: 4),
          Expanded(
            child: Text(
              widget.category.name,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: widget.category.color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.category.icon, size: 14, color: AppColors.primary),
                SizedBox(width: 4),
                Text(
                  widget.category.name,
                  style: TextStyle(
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
    final images = _gallery;
    if (images.length <= 1) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
          child: ProductImage(
            url: widget.product.imageUrl,
            tint: widget.category.color,
            fallbackIcon: widget.category.icon,
            aspect: 1.0,
            radius: 24,
            paddingFactor: 0.10,
          ),
        ),
      );
    }
    return FadeTransition(
      opacity: animation,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1.0,
            child: PageView.builder(
              controller: _heroController,
              itemCount: images.length,
              onPageChanged: (i) => setState(() => _heroPage = i),
              itemBuilder: (c, i) => ProductImage(
                url: images[i],
                tint: widget.category.color,
                fallbackIcon: widget.category.icon,
                aspect: 1.0,
                radius: 24,
                paddingFactor: 0.10,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < images.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _heroPage ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _heroPage ? AppColors.primary : AppColors.divider,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVideos() {
    final videos = widget.product.videos;
    if (videos.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final v in videos)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () async {
                final uri = Uri.tryParse(v);
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: widget.category.color.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.play_arrow_rounded, color: AppColors.primary, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'فيديو المنتج',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildInfo() {
    final animation = _phase(0.25, 0.8);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(begin: Offset(0, 0.06), end: Offset.zero)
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
                    style: TextStyle(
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
                      onTap: () async {
                        if (!await SignInGate.require(context, 'المفضلة')) return;
                        widget.favorites.toggle(widget.product);
                      },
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
            SizedBox(height: 4),
            Text(
              widget.product.unit,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  Icon(Icons.payments_outlined, size: 20, color: AppColors.primary),
                  SizedBox(width: 10),
                  Text(
                    AppConstants.formatMoney(widget.product.price),
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            if (widget.product.description.isNotEmpty)
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الوصف',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      widget.product.description,
                      style: TextStyle(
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
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.shopping_cart_outlined, size: 18, color: AppColors.primary),
          SizedBox(width: 8),
          Text(
            'لديك $count من هذا المنتج في السلة',
            style: TextStyle(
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
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildStepper(),
          SizedBox(width: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: 200),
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
                        : 'أضف للسلة • ${AppConstants.formatMoney(total)}',
                    style: TextStyle(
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
              style: TextStyle(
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