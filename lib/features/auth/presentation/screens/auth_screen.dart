import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/services/auth_service.dart';
import '../../../../core/services/session_service.dart';
import '../../../../core/services/ai_bridge.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/branch_service.dart';
import '../../../../core/deep_link.dart';
import '../../../../core/widgets/shell_screen.dart';
import '../../../cart/cart_controller.dart';
import '../../../drivers/drivers_controller.dart';
import '../../../favorites/favorite_controller.dart';

/// شاشة الدخول — تصميم جديد: خلفية موجات، صورة أبراج شبام، أيقونة حاضر،
/// واسم الفرع بلون الفرع (أخضر لبحران، وردي لغنيمة).
class AuthScreen extends StatefulWidget {
  final CartController cart;
  final FavoriteController favorites;
  final DriversController drivers;

  AuthScreen({
    super.key,
    required this.cart,
    required this.favorites,
    required this.drivers,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _name = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _resumeIfSignedIn();
  }

  /// جلسة Google محفوظة؟ نتجاوز شاشة الدخول مباشرة.
  Future<void> _resumeIfSignedIn() async {
    final user = await AuthService.restoreSession();
    if (!mounted || user == null) return;
    _enterApp(saveName: AuthService.displayNameOrNull);
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _enterApp({String? saveName}) {
    if (_busy) return;
    setState(() => _busy = true);
    final name = (saveName ?? '').trim();
    if (name.isNotEmpty) SessionService.savedCustomerName = name;
    // لو جاء المستخدم من رابط منتج، الرابط يحدد المحل: نفتحه مباشرة ونعرض
    // المنتج بدل ما نوقفه على شاشة اختيار المحل.
    if (DeepLink.hasProduct && DeepLink.branchId != null) {
      _enterFromLink();
      return;
    }
    // الدخول صار قبل اختيار المحل: بعد تسجيل الدخول نختار المحل ثم ندخل.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => BranchPickerScreen(
          onSelected: (id) async {
            AiBridge.cart.switchBranch(id);
            SupabaseService.switchToBranch(id);
          },
          next: ShellScreen(
            cart: widget.cart,
            favorites: widget.favorites,
            drivers: widget.drivers,
          ),
        ),
      ),
    );
  }

  Future<void> _enterFromLink() async {
    await DeepLink.applyBranch();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => ShellScreen(
          cart: widget.cart,
          favorites: widget.favorites,
          drivers: widget.drivers,
        ),
      ),
    );
  }

  /// زر «متابعة» — يحتاج الاسم ثم يدخل.
  void _onContinuePressed() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _nameFocus.requestFocus();
      AppToast.show(
        context,
        'اكتب اسمك للمتابعة، أو اضغط «المتابعة كضيف».',
        kind: ToastKind.info,
      );
      return;
    }
    _enterApp(saveName: name);
  }

  /// زر «المتابعة كضيف» — دخول بدون اسم.
  void _onGuestPressed() => _enterApp();

  Future<void> _onGooglePressed() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await AuthService.signInWithGoogle(context);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) _enterApp(saveName: AuthService.displayName);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) {
        // شاشة دخول واحدة للتطبيق كله: علامة «حاضر» وخلفية فاتحة محايدة،
        // بلا لون محل، لأن المحل يُختار بعد الدخول.
        final primary = AppPalette.light.primary;
        final primaryDark = AppPalette.light.primaryDark;
        final storeName = 'حاضر';
        final tagline = 'سجّل مرة واحدة — تدخل كل محلات حاضر';

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _WavesBackdropPainter(
                    primary: primary,
                    background: AppColors.background,
                  ),
                ),
              ),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 16),
                          Center(
                            child: _AppBadge(
                              primary: primary,
                              primaryDark: primaryDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            storeName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: primary,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            tagline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 12.5,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _buildCard(primary, primaryDark),
                          const SizedBox(height: 12),
                          Text(
                              'توصيل سريع  •  جودة مضمونة  •  دعم متواصل',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCard(Color primary, Color primaryDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'الاسم',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            focusNode: _nameFocus,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _onContinuePressed(),
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'مثال: أبو فهد',
              hintStyle: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              prefixIcon: Icon(
                Icons.person_outline_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: primary, width: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primary, primaryDark],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: FilledButton(
                    onPressed: _busy ? null : _onContinuePressed,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _busy
                              ? 'جارٍ الدخول...'
                              : (AuthService.gateActive ? 'متابعة كضيف' : 'متابعة'),
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.arrow_back_rounded,
                          size: 18,
                          color: Colors.white,
                          textDirection: TextDirection.ltr,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  onPressed: _busy ? null : _onGuestPressed,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    side: BorderSide(color: primary.withValues(alpha: 0.45)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'المتابعة كضيف',
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Divider(color: AppColors.divider)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'أو',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(child: Divider(color: AppColors.divider)),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _busy ? null : _onGooglePressed,
            icon: SvgPicture.asset(
              'assets/images/google_g.svg',
              width: 21,
              height: 21,
            ),
            label: Text(
              'تسجيل الدخول بحساب Google',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              side: BorderSide(color: AppColors.divider),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          if (AuthService.gateActive) ...[
            const SizedBox(height: 10),
            Text(
              'الضيف يتصفّح ويجهّز سلته، لكن الطلب والمفضلة وغنّوم تحتاج حساب Google.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// أيقونة التطبيق: مربع بلون الفرع وبداخله شعار «حاضر» الأبيض.
class _AppBadge extends StatelessWidget {
  final Color primary;
  final Color primaryDark;
  const _AppBadge({required this.primary, required this.primaryDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 104,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: primary.withValues(alpha: 0.10),
      ),
      child: Container(
        width: 84,
        height: 84,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [primary, primaryDark],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.30),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Image.asset(
            'assets/images/hader_mark_white.png',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

/// خلفية موجات ناعمة بلون الفرع.
class _WavesBackdropPainter extends CustomPainter {
  final Color primary;
  final Color background;
  _WavesBackdropPainter({required this.primary, required this.background});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(primary.withValues(alpha: 0.16), background),
            background,
            Color.alphaBlend(primary.withValues(alpha: 0.10), background),
          ],
          stops: const [0.0, 0.42, 1.0],
        ).createShader(rect),
    );

    // موجة علوية
    final top1 = Path()
      ..moveTo(0, 0)
      ..lineTo(0, h * 0.13)
      ..quadraticBezierTo(w * 0.30, h * 0.22, w * 0.60, h * 0.13)
      ..quadraticBezierTo(w * 0.84, h * 0.06, w, h * 0.14)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(top1, Paint()..color = primary.withValues(alpha: 0.13));

    final top2 = Path()
      ..moveTo(0, 0)
      ..lineTo(0, h * 0.06)
      ..quadraticBezierTo(w * 0.40, h * 0.14, w * 0.72, h * 0.06)
      ..quadraticBezierTo(w * 0.90, h * 0.02, w, h * 0.08)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(top2, Paint()..color = primary.withValues(alpha: 0.10));

    // موجات سفلية
    final bottom1 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.90)
      ..quadraticBezierTo(w * 0.28, h * 0.80, w * 0.55, h * 0.89)
      ..quadraticBezierTo(w * 0.82, h * 0.98, w, h * 0.88)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(bottom1, Paint()..color = primary.withValues(alpha: 0.11));

    final bottom2 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.96)
      ..quadraticBezierTo(w * 0.35, h * 0.90, w * 0.66, h * 0.97)
      ..quadraticBezierTo(w * 0.88, h * 1.01, w, h * 0.95)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(bottom2, Paint()..color = primary.withValues(alpha: 0.09));
  }

  @override
  bool shouldRepaint(covariant _WavesBackdropPainter old) =>
      old.primary != primary || old.background != background;
}
