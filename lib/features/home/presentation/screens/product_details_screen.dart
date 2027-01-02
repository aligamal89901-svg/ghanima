import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/widgets/product_image.dart';
import '../../../../core/widgets/soft_waves.dart';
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

  void _addToCart() {
    if (widget.product.isOutOfStock) {
      AppToast.show(context, 'نفدت الكمية — لا يمكن طلب هذا المنتج حالياً',
          kind: ToastKind.error, bottomInset: 100);
      return;
    }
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

  /// صفحات المعرض: الغلاف ثم الصور الإضافية ثم الفيديوهات، كلها في نفس السحب.
  List<_GalleryPage> get _gallery {
    final pages = <_GalleryPage>[];
    final cover = widget.product.imageUrl;
    if (cover != null && cover.trim().isNotEmpty) {
      pages.add(_GalleryPage(cover.trim()));
    }
    for (final image in widget.product.images) {
      if (image.trim().isNotEmpty) pages.add(_GalleryPage(image.trim()));
    }
    for (final video in widget.product.videos) {
      if (video.trim().isNotEmpty) pages.add(_GalleryPage(video.trim(), isVideo: true));
    }
    return pages;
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
    final unit = widget.product.unit.trim();
    final description = widget.product.description.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: SoftWavesBackground(color: AppColors.primary, height: 210),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16, 6, 16, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroCard(),
                        SizedBox(height: 16),
                        _buildBrandLine(),
                        SizedBox(height: 6),
                        _buildTitle(),
                        if (unit.isNotEmpty) ...[
                          SizedBox(height: 12),
                          _buildSizeChip(unit),
                        ],
                        SizedBox(height: 14),
                        _buildPriceLine(),
                        if (description.isNotEmpty) ...[
                          SizedBox(height: 18),
                          _buildDescription(description),
                        ],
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
        ],
      ),
    );
  }

  /// الصف العلوي كما في التصميم المرجعي: رجوع واسم التصنيف على اليسار،
  /// والمفضلة والمشاركة على اليمين.
  Widget _buildTopBar() {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
      child: Row(
        children: [
          _circleButton(
            icon: Icons.ios_share_rounded,
            onTap: _shareProduct,
          ),
          SizedBox(width: 10),
          ListenableBuilder(
            listenable: widget.favorites,
            builder: (context, child) {
              final isFavorite = widget.favorites.isFavorite(widget.product);
              return _circleButton(
                icon: isFavorite ? Icons.favorite : Icons.favorite_border,
                active: isFavorite,
                onTap: () async {
                  if (!await SignInGate.require(context, 'المفضلة')) return;
                  widget.favorites.toggle(widget.product);
                },
              );
            },
          ),
          const Spacer(),
          _buildCategoryChip(),
          SizedBox(width: 10),
          _circleButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  Widget _circleButton({
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: active ? AppColors.primary.withValues(alpha: 0.12) : AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? AppColors.primary.withValues(alpha: 0.45) : AppColors.divider,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.07),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: 20,
          color: active ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildCategoryChip() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(widget.category.icon, size: 14, color: AppColors.primary),
          SizedBox(width: 6),
          Text(
            widget.category.name,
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

  /// بطاقة الصورة: خلفية بيضاء بالكامل بظل ناعم، حتى تذوب صور المنتجات
  /// ذات الخلفية البيضاء فيها، ونقاط التمرير داخل البطاقة كما في التصميم.
  Widget _buildHeroCard() {
    final animation = _phase(0.0, 0.6);
    final pages = _gallery;
    final showDots = pages.length > 1;

    Widget page(Widget child) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(animation),
            child: child,
          ),
        );

    final card = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.10),
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            AspectRatio(
              aspectRatio: 1.2,
              child: pages.length <= 1
                  ? Padding(
                      padding: EdgeInsets.all(30),
                      child: pages.first.isVideo
                          ? _videoPage(pages.first.url)
                          : ProductImage(
                              url: pages.first.url,
                              tint: widget.category.color,
                              fallbackIcon: widget.category.icon,
                              radius: 0,
                              bare: true,
                            ),
                    )
                  : PageView.builder(
                      controller: _heroController,
                      itemCount: pages.length,
                      onPageChanged: (i) => setState(() => _heroPage = i),
                      itemBuilder: (c, i) => Padding(
                        padding: EdgeInsets.all(30),
                        child: pages[i].isVideo
                            ? _videoPage(pages[i].url)
                            : ProductImage(
                                url: pages[i].url,
                                tint: widget.category.color,
                                fallbackIcon: widget.category.icon,
                                radius: 0,
                                bare: true,
                              ),
                      ),
                    ),
            ),
            // عدد الصور في زاوية الصورة السفلية، بخط أسود خفيف.
            if (showDots)
              PositionedDirectional(
                bottom: 10,
                start: 16,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    '${_heroPage + 1} / ${pages.length}',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.black45,
                    ),
                  ),
                ),
              ),
            if (showDots)
              PositionedDirectional(
                bottom: 14,
                start: 0,
                end: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _heroPage ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _heroPage
                              ? AppColors.primary
                              : AppColors.primary.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );

    return page(card);
  }

  /// سطر «المحل • التصنيف» الصغير تحت الصورة.
  Widget _buildBrandLine() {
    return Text(
      '${AppConstants.branchShortName} • ${widget.category.name}',
      style: TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    );
  }

  Widget _buildTitle() {
    final animation = _phase(0.15, 0.7);
    return FadeTransition(
      opacity: animation,
      child: Text(
        widget.product.name,
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 25,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
          height: 1.3,
        ),
      ),
    );
  }

  /// شريحة الحجم من بيانات العبوة في المنتج (مثال: الحجم: 200 مل).
  Widget _buildSizeChip(String unit) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'الحجم: $unit',
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildPriceLine() {
    return Row(
      children: [
        Icon(Icons.local_offer_outlined, size: 22, color: AppColors.primary),
        SizedBox(width: 8),
        Text(
          AppConstants.formatMoney(widget.product.price),
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  /// الوصف كنص عادي بلا عنوان ولا نقاط — واضح أنه وصف المنتج.
  Widget _buildDescription(String description) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        description,
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 14.5,
          height: 1.9,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  /// صفحة فيديو داخل نفس معرض الصور: ملصق من الفيديو نفسه وزر تشغيل،
  /// والضغط يفتح المشغّل. لا توجد بطاقة فيديو منفصلة تحت الوصف.
  Widget _videoPage(String url) {
    final poster = _videoPoster(url);
    return GestureDetector(
      onTap: () async {
        final uri = Uri.tryParse(url);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (poster != null)
            Image.network(
              poster,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : const SizedBox.shrink(),
            ),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(Icons.play_arrow_rounded, size: 38, color: AppColors.primary),
            ),
          ),
          PositionedDirectional(
            bottom: 10,
            start: 0,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'فيديو',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ملصق الفيديو من Cloudinary: /video/upload/... → /video/upload/so_0/....jpg
  String? _videoPoster(String url) {
    const marker = '/video/upload/';
    final at = url.indexOf(marker);
    if (at < 0) return null;
    final head = url.substring(0, at + marker.length);
    var rest = url.substring(at + marker.length);
    final dot = rest.lastIndexOf('.');
    if (dot > 0) rest = rest.substring(0, dot);
    if (rest.isEmpty) return null;
    return '${head}so_0/$rest.jpg';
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

  Future<void> _shareProduct() async {
    final text = '${widget.product.name}\n'
        '${AppConstants.formatMoney(widget.product.price)}\n'
        '${AppConstants.branchShortName} • ${widget.category.name}';
    await SharePlus.instance.share(ShareParams(text: text));
  }

  Widget _buildBottomBar(double total) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadiusDirectional.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: GestureDetector(
                key: ValueKey(_justAdded),
                onTap: _justAdded ? null : _addToCart,
                child: Container(
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _justAdded
                          ? [AppColors.primaryDark, AppColors.primaryDark]
                          : [AppColors.primary, AppColors.primaryDark],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined, size: 19, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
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
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: 12),
          _buildStepper(),
        ],
      ),
    );
  }

  Widget _buildStepper() {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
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
        height: 54,
        child: Icon(
          icon,
          size: 18,
          color: onTap == null ? AppColors.divider : AppColors.primary,
        ),
      ),
    );
  }
}

/// صفحة واحدة في معرض المنتج: صورة أو فيديو.
class _GalleryPage {
  final String url;
  final bool isVideo;
  const _GalleryPage(this.url, {this.isVideo = false});
}
