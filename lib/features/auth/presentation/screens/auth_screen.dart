import 'dart:async';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/app_constants.dart';
import '../../../../core/services/session_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ghanima_mascot.dart';
import '../../../../core/widgets/micro.dart';
import '../../../../core/widgets/shell_screen.dart';
import '../../../cart/cart_controller.dart';
import '../../../drivers/drivers_controller.dart';
import '../../../favorites/favorite_controller.dart';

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

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final TextEditingController _name = TextEditingController();
  MascotMood _mood = MascotMood.idle;
  bool _cover = false;
  bool _busy = false;
  double _watch = 0;
  Timer? _coverResetTimer;
  Timer? _guestTimer1;
  Timer? _guestTimer2;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _controller.forward();
    _name.addListener(() {
      final len = _name.text.characters.length;
      setState(() => _watch = -1 + 2 * (len / 14).clamp(0.0, 1.0));
    });
  }

  @override
  void dispose() {
    _coverResetTimer?.cancel();
    _guestTimer1?.cancel();
    _guestTimer2?.cancel();
    _controller.dispose();
    _name.dispose();
    super.dispose();
  }

  Animation<double> _phase(double start, double end) {
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  void _onGooglePressed() {
    _coverResetTimer?.cancel();
    setState(() {
      _cover = true;
      _mood = MascotMood.sad;
    });
    _coverResetTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => _cover = false);
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Text(
            'تسجيل الدخول عبر Google غير متوفر حاليًا. يمكنك المتابعة كضيف.',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              color: Colors.white,
            ),
          ),
        ),
      );
  }

  void _onGuestPressed() {
    if (_busy) return;
    _guestTimer1?.cancel();
    _guestTimer2?.cancel();
    setState(() {
      _busy = true;
      _mood = MascotMood.checking;
    });
    final name = _name.text.trim();
    if (name.isNotEmpty) SessionService.savedCustomerName = name;
    _guestTimer1 = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() => _mood = MascotMood.happy);
      BurstOverlay.show(context);
      _guestTimer2 = Timer(const Duration(milliseconds: 650), () {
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
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: -80,
              right: -60,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: -70,
              left: -50,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLogo(),
                    const SizedBox(height: 16),
                    _buildHeadline(),
                    const SizedBox(height: 16),
                    _buildNameField(),
                    const SizedBox(height: 16),

                    const SizedBox(height: 28),
                    _buildGoogleButton(),
                    const SizedBox(height: 12),
                    _buildGuestButton(),
                    const SizedBox(height: 20),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo() {
    final animation = _phase(0.0, 0.5);
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.9, end: 1.0).animate(animation),
        child: GhanimaMascot(
          size: 150,
          watch: _watch,
          cover: _cover,
          mood: _mood,
        ),
      ),
    );
  }

  Widget _buildHeadline() {
    return FadeTransition(
      opacity: _phase(0.15, 0.65),
      child: Column(
        children: [
          Text(
            AppConstants.storeName,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'سجّل دخولك للمتابعة',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameField() {
    return FadeTransition(
      opacity: _phase(0.25, 0.75),
      child: TextField(
        controller: _name,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 14,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'اسمك (اختياري) — عيوني تتبع كتابتك',
          hintStyle: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
          prefixIcon: Icon(
            Icons.badge_outlined,
            color: AppColors.primary,
            size: 20,
          ),
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.divider),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.primary, width: 1.6),
          ),
        ),
      ),
    );
  }

  Widget _buildGoogleButton() {
    final animation = _phase(0.45, 0.95);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(animation),
        child: Pressable(
          onTap: _onGooglePressed,
          child: Container(
            height: 54,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FaIcon(
                    FontAwesomeIcons.google,
                    size: 20,
                    color: const Color(0xFF4285F4),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'تسجيل الدخول باستخدام Google',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGuestButton() {
    final animation = _phase(0.45, 0.95);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(animation),
        child: Pressable(
          onTap: _busy ? null : _onGuestPressed,
          child: Container(
            height: 54,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: _busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.person_outline,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'المتابعة كضيف',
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
    );
  }

  Widget _buildFooter() {
    return FadeTransition(
      opacity: _phase(0.6, 1.0),
      child: Text(
        '${AppConstants.storeName} · v${AppConstants.appVersion}',
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 11,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
