import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/deep_link.dart';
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
  Timer? _autoTimer;
  bool _videoPlaying = false;
  final PageController _heroController = PageController();
  int _heroPage = 0;

  /// كل كم ثانية ينتقل المعرض للصورة التالية تلقائياً.
  static const Duration _autoAdvanceEvery = Duration(seconds: 4);

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 600),
    );
    _entranceController.forward();
    _restartAutoAdvance();
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _autoTimer?.cancel();
    _heroController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  /// التشغيل التلقائي يتحرك بين الصور فقط، ولا يهبط على صفحة فيديو أبداً.
  /// الفيديو ما ينقلك إليه إلا أنت بالسحب أو الضغط على النقطة.
  void _restartAutoAdvance() {
    _autoTimer?.cancel();
    if (_gallery.where((page) => !page.isVideo).length < 2) return;
    _autoTimer = Timer.periodic(_autoAdvanceEvery, (_) => _autoAdvanceStep());
  }

  void _autoAdvanceStep() {
    if (!mounted || _videoPlaying) return;
    final pages = _gallery;
    if (_heroPage < 0 || _heroPage >= pages.length) return;
    if (pages[_heroPage].isVideo) return;
    if (pages.where((page) => !page.isVideo).length < 2) return;
    var next = _heroPage;
    for (var step = 1; step <= pages.length; step++) {
      final i = (_heroPage + step) % pages.length;
      if (!pages[i].isVideo) {
        next = i;
        break;
      }
    }
    if (next == _heroPage) return;
    _heroController.animateToPage(
      next,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
    );
  }

  void _onVideoPlayingChanged(bool playing) {
    _videoPlaying = playing;
    if (playing) {
      _autoTimer?.cancel();
    } else {
      _restartAutoAdvance();
    }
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
                      onPageChanged: (i) {
                        setState(() => _heroPage = i);
                        _restartAutoAdvance();
                      },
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

  /// صفحة فيديو داخل نفس معرض الصور: ملصق وزر تشغيل، والتشغيل يصير في نفس
  /// المكان داخل المعرض — ما تفتح صفحة مشغّل منفصلة أبداً.
  Widget _videoPage(String url) {
    return _InlineVideo(url: url, onPlayingChanged: _onVideoPlayingChanged);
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
    final link = DeepLink.productUrl(id: widget.product.id);
    final text = '${widget.product.name}\n'
        '${AppConstants.formatMoney(widget.product.price)}\n'
        '${AppConstants.branchShortName} • ${widget.category.name}\n\n'
        '$link';
    // على الويب: لو المتصفح ما يدعم مشاركة النظام (مثل متصفح الكمبيوتر)
    // ننسخ الرابط بدل ما يفتح بريد. على الجوال تفتح قائمة المشاركة عادي.
    if (kIsWeb) {
      try {
        await SharePlus.instance.share(
          ShareParams(
            text: text,
            subject: widget.product.name,
            mailToFallbackEnabled: false,
          ),
        );
      } catch (_) {
        await Clipboard.setData(ClipboardData(text: text));
        if (mounted) {
          AppToast.show(context, 'تم نسخ رابط المنتج — الصقه في أي تطبيق');
        }
      }
      return;
    }
    await SharePlus.instance.share(
      ShareParams(text: text, subject: widget.product.name),
    );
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

/// ملصق الفيديو من Cloudinary: /video/upload/... → /video/upload/so_0,f_jpg/....jpg
/// (بلا f_jpg يرجع Cloudinary الفيديو نفسه بدل صورة الإطار الأول).
String? _videoPosterUrl(String url) {
  const marker = '/video/upload/';
  final at = url.indexOf(marker);
  if (at < 0) return null;
  final head = url.substring(0, at + marker.length);
  var rest = url.substring(at + marker.length);
  final dot = rest.lastIndexOf('.');
  if (dot > 0) rest = rest.substring(0, dot);
  if (rest.isEmpty) return null;
  return '${head}so_0,f_jpg/$rest.jpg';
}

/// رابط تشغيل مضمون لأي فيديو مرفوع من الجوال: نطلب من Cloudinary تسليم
/// mp4 بترميز h264 (vc_h264,f_mp4) حتى لو كان الأصل mov أو HEVC أو أي صيغة
/// لا يفكها متصفح الهاتف. أي رابط غير Cloudinary يبقى كما هو.
String _videoPlaybackUrl(String url) {
  const marker = '/video/upload/';
  final at = url.indexOf(marker);
  if (at < 0) return url;
  final head = url.substring(0, at + marker.length);
  final rest = url.substring(at + marker.length);
  if (rest.startsWith('vc_h264') || rest.startsWith('f_mp4')) return url;
  return '${head}vc_h264,f_mp4/$rest';
}

/// مشغّل الفيديو داخل صفحة المعرض نفسها: قبل التشغيل يظهر الملصق وزر التشغيل،
/// وبعد الضغط يشتغل الفيديو في نفس المكان بلا فتح صفحة أو مشغّل خارجي.
class _InlineVideo extends StatefulWidget {
  final String url;
  final ValueChanged<bool> onPlayingChanged;
  const _InlineVideo({required this.url, required this.onPlayingChanged});

  @override
  State<_InlineVideo> createState() => _InlineVideoState();
}

class _InlineVideoState extends State<_InlineVideo> {
  VideoPlayerController? _controller;
  bool _starting = false;
  bool _failed = false;

  @override
  void dispose() {
    _controller?.removeListener(_onValue);
    _controller?.dispose();
    widget.onPlayingChanged(false);
    super.dispose();
  }

  void _onValue() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    setState(() {});
    if (controller.value.isCompleted) widget.onPlayingChanged(false);
  }

  Future<void> _start() async {
    if (_starting) return;
    if (kIsWeb) {
      // على الويب يرسم video_player عنصر <video> حقيقياً فوق الصفحة، وFlutter
      // يخطئ في حساب موضعه داخل PageView قابل للتمرير: يظهر شريط أو مستطيل
      // منفصل خارج البطاقة. نفتح المشغّل في صفحة كاملة مستقلة، مستطيله هو
      // الشاشة كلها بلا تمرير ولا قص، فيُرسم في مكانه على كل الأجهزة.
      await _openFullScreen();
      return;
    }
    setState(() {
      _starting = true;
      _failed = false;
    });
    final controller =
        VideoPlayerController.networkUrl(Uri.parse(_videoPlaybackUrl(widget.url)));
    try {
      await controller.initialize();
      await controller.setLooping(false);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(_onValue);
      setState(() {
        _controller = controller;
        _starting = false;
      });
      widget.onPlayingChanged(true);
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _starting = false;
        _failed = true;
      });
    }
  }

  Future<void> _openFullScreen() async {
    if (!mounted) return;
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        pageBuilder: (_, _, _) => _FullScreenVideo(url: widget.url),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  Future<void> _toggle() async {
    final controller = _controller;
    if (controller == null) return;
    if (controller.value.isPlaying) {
      await controller.pause();
      widget.onPlayingChanged(false);
    } else {
      if (controller.value.isCompleted) {
        await controller.seekTo(Duration.zero);
      }
      await controller.play();
      widget.onPlayingChanged(true);
    }
    if (mounted) setState(() {});
  }

  Future<void> _openExternally() async {
    final uri = Uri.tryParse(widget.url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _playBubble({double size = 64, double icon = 38}) {
    return Container(
      width: size,
      height: size,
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
      child: Icon(Icons.play_arrow_rounded, size: icon, color: AppColors.primary),
    );
  }

  Widget _tag(String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      final poster = _videoPosterUrl(widget.url);
      final ratio = controller.value.aspectRatio;
      return GestureDetector(
        onTap: _toggle,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // الملصق يبقى خلف الفيديو دائماً: لو تعذّر رسم الصورة على جهاز
            // ما، يظل المستخدم يرى إطار المنتج بدل شاشة بيضاء.
            if (poster != null)
              Image.network(
                poster,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : const SizedBox.shrink(),
              ),
            Center(
              child: AspectRatio(
                aspectRatio: (ratio > 0 && ratio.isFinite) ? ratio : 1.0,
                child: VideoPlayer(controller),
              ),
            ),
            if (!controller.value.isPlaying) Center(child: _playBubble()),
            PositionedDirectional(
              bottom: 0,
              start: 0,
              end: 0,
              child: VideoProgressIndicator(
                controller,
                allowScrubbing: false,
                colors: VideoProgressColors(
                  playedColor: AppColors.primary,
                  bufferedColor: AppColors.primary.withValues(alpha: 0.35),
                  backgroundColor: Colors.black26,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final poster = _videoPosterUrl(widget.url);
    return GestureDetector(
      onTap: _starting ? null : (_failed ? _openExternally : _start),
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
          if (_starting)
            Center(
              child: SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            )
          else
            Center(child: _playBubble()),
          if (_failed)
            Align(
              alignment: AlignmentDirectional.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 34),
                child: _tag('تعذر التشغيل — اضغط لتفتح الفيديو'),
              ),
            ),
          PositionedDirectional(
            bottom: 10,
            start: 0,
            child: _tag('فيديو'),
          ),
        ],
      ),
    );
  }
}

/// مشغّل الفيديو في صفحة كاملة: يُستخدم على الويب لأن عنصر الفيديو هناك
/// يُرسم فوق الصفحة ولا يُقص، ووضعه داخل بطاقة قابلة للتمرير يجعله يظهر
/// خارج مكانه. الشاشة كلها مستطيل ثابت، فيظهر الفيديو في وسطه دائماً.
class _FullScreenVideo extends StatefulWidget {
  final String url;
  const _FullScreenVideo({required this.url});

  @override
  State<_FullScreenVideo> createState() => _FullScreenVideoState();
}

class _FullScreenVideoState extends State<_FullScreenVideo> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(_videoPlaybackUrl(widget.url)),
    );
    try {
      await controller.initialize();
      await controller.setLooping(false);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(_onValue);
      setState(() => _controller = controller);
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  void _onValue() {
    if (mounted) setState(() {});
  }

  Future<void> _toggle() async {
    final controller = _controller;
    if (controller == null) return;
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      if (controller.value.isCompleted) await controller.seekTo(Duration.zero);
      await controller.play();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.removeListener(_onValue);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ratio = (controller != null && controller.value.aspectRatio > 0)
        ? controller.value.aspectRatio
        : 9 / 16;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _toggle,
              behavior: HitTestBehavior.opaque,
              child: Center(
                child: controller == null
                    ? (_failed
                        ? const Text(
                            'تعذر تشغيل الفيديو',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          )
                        : const CircularProgressIndicator(color: Colors.white))
                    : AspectRatio(
                        aspectRatio: ratio,
                        child: VideoPlayer(controller),
                      ),
              ),
            ),
          ),
          if (controller != null && !controller.value.isPlaying)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Icon(
                    Icons.play_arrow_rounded,
                    size: 78,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 30),
                ),
              ),
            ),
          ),
          if (controller != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: VideoProgressIndicator(
                  controller,
                  allowScrubbing: true,
                  colors: VideoProgressColors(
                    playedColor: AppColors.primary,
                    bufferedColor: AppColors.primary.withValues(alpha: 0.35),
                    backgroundColor: Colors.white24,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
