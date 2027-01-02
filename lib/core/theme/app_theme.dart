import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPalette {
  final Color primary;
  final Color primaryDark;
  final Color secondary;
  final Color background;
  final Color surface;
  final Color textPrimary;
  final Color textSecondary;
  final Color divider;

  AppPalette({
    required this.primary,
    required this.primaryDark,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.divider,
  });

  static AppPalette light = AppPalette(
    primary: Color(0xFFC2185B),
    primaryDark: Color(0xFF8E1043),
    secondary: Color(0xFFD97706),
    background: Color(0xFFFDF6F8),
    surface: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF1A1A1A),
    textSecondary: Color(0xFF6B7280),
    divider: Color(0xFFE5E7EB),
  );

  static AppPalette dark = AppPalette(
    primary: Color(0xFFE0558C),
    primaryDark: Color(0xFFB03066),
    secondary: Color(0xFFF59E0B),
    background: Color(0xFF141118),
    surface: Color(0xFF1E1A22),
    textPrimary: Color(0xFFF4EEF2),
    textSecondary: Color(0xFFA79DA6),
    divider: Color(0xFF332D38),
  );

  static final bahrainLight = AppPalette(
    primary: Color(0xFF0B6B3A),
    primaryDark: Color(0xFF064A28),
    secondary: Color(0xFFC9A227),
    background: Color(0xFFF6F1DE),
    surface: Color(0xFFFFFDF4),
    textPrimary: Color(0xFF123524),
    textSecondary: Color(0xFF5F6F5A),
    divider: Color(0xFFE2D3A8),
  );
  static final bahrainDark = AppPalette(
    primary: Color(0xFF35A866),
    primaryDark: Color(0xFF0B3D27),
    secondary: Color(0xFFD4AF37),
    background: Color(0xFF071A12),
    surface: Color(0xFF0E2A1D),
    textPrimary: Color(0xFFF5EED6),
    textSecondary: Color(0xFFB8C4B0),
    divider: Color(0xFF2A4A38),
  );
}

class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  static final GlobalKey<OverlayState> overlayKey = GlobalKey<OverlayState>();
  static final GlobalKey boundaryKey = GlobalKey();

  ThemeMode _mode = ThemeMode.light;
  bool _platformDark = false;
  bool _watchingBrightness = false;
  int branchId = 1;
  void setBranch(int id) { if (branchId == id) return; branchId = id; notifyListeners(); }
  ThemeMode get mode => _mode;

  /// الوضع الفعلي الآن: مع «اتباع النظام» يتبع سطوع الجهاز.
  bool get isDark {
    if (_mode == ThemeMode.system) return _platformDark;
    return _mode == ThemeMode.dark;
  }

  AppPalette get palette => branchId == 2 ? (isDark ? AppPalette.bahrainDark : AppPalette.bahrainLight) : (isDark ? AppPalette.dark : AppPalette.light);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('theme_mode');
    if (saved == 'dark') {
      _mode = ThemeMode.dark;
    } else if (saved == 'system') {
      _mode = ThemeMode.system;
    } else {
      _mode = (prefs.getBool('dark_mode') ?? false) ? ThemeMode.dark : ThemeMode.light;
    }
    _platformDark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    if (!_watchingBrightness) {
      _watchingBrightness = true;
      WidgetsBinding.instance.platformDispatcher.onPlatformBrightnessChanged = () {
        final dark =
            WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
        if (dark == _platformDark) return;
        _platformDark = dark;
        if (_mode == ThemeMode.system) notifyListeners();
      };
    }
    notifyListeners();
  }

  Future<void> setMode(ThemeMode value) async {
    if (_mode == value) return;
    _mode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', value.name);
    await prefs.setBool('dark_mode', isDark);
    notifyListeners();
  }

  Future<void> setDark(bool value) =>
      setMode(value ? ThemeMode.dark : ThemeMode.light);

  Future<void> toggleWithReveal(BuildContext context, {Offset? origin}) async {
    final overlay = overlayKey.currentState;
    Uint8List? oldBytes;
    Size? size;

    if (overlay != null) {
      final boundary =
          boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      final overlayBox = overlay.context.findRenderObject() as RenderBox?;
      if (boundary != null && overlayBox != null && boundary.hasSize) {
        size = overlayBox.size;
        final image = await boundary.toImage(pixelRatio: 1.5);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        oldBytes = data?.buffer.asUint8List();
      }
    }

    _mode = isDark ? ThemeMode.light : ThemeMode.dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', _mode.name);
    await prefs.setBool('dark_mode', isDark);
    notifyListeners();

    if (overlay == null || oldBytes == null || size == null) return;
    final Uint8List bytes = oldBytes;
    final Size sz = size;
    await Future<void>.delayed(Duration(milliseconds: 60));

    final center = origin ?? Offset(size.width / 2, size.height / 2);
    final maxRadius = [
      (center - Offset.zero).distance,
      (center - Offset(size.width, 0)).distance,
      (center - Offset(0, size.height)).distance,
      (center - Offset(size.width, size.height)).distance,
    ].reduce((a, b) => a > b ? a : b);

    final controller = AnimationController(
      vsync: overlay,
      duration: Duration(milliseconds: 520),
    );
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => AnimatedBuilder(
        animation: controller,
        builder: (_, _) => IgnorePointer(
          child: ClipPath(
            clipper: _RevealClipper(
              origin: center,
              radius: controller.value * (maxRadius + 40),
            ),
            child: Image.memory(
              bytes,
              width: sz.width,
              height: sz.height,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    await controller.forward();
    entry.remove();
    controller.dispose();
  }
}

class _RevealClipper extends CustomClipper<Path> {
  final Offset origin;
  final double radius;

  _RevealClipper({required this.origin, required this.radius});

  @override
  Path getClip(Size size) {
    final full = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    if (radius <= 0) return full;
    final hole = Path()..addOval(Rect.fromCircle(center: origin, radius: radius));
    return Path.combine(PathOperation.difference, full, hole);
  }

  @override
  bool shouldReclip(covariant _RevealClipper oldClipper) =>
      oldClipper.radius != radius || oldClipper.origin != origin;
}

class AppColors {
  static Color get primary => ThemeController.instance.palette.primary;
  static Color get primaryDark => ThemeController.instance.palette.primaryDark;
  static Color get secondary => ThemeController.instance.palette.secondary;
  static Color get background => ThemeController.instance.palette.background;
  static Color get surface => ThemeController.instance.palette.surface;
  static Color get textPrimary => ThemeController.instance.palette.textPrimary;
  static Color get textSecondary => ThemeController.instance.palette.textSecondary;
  static Color get divider => ThemeController.instance.palette.divider;
}

class AppTextStyles {
  static const String fontFamily = 'IBM Plex Sans Arabic';

  static TextStyle get h1 => TextStyle(
        fontFamily: fontFamily,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: AppColors.textPrimary,
      );

  static TextStyle get h2 => TextStyle(
        fontFamily: fontFamily,
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppColors.textPrimary,
      );

  static TextStyle get h3 => TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: AppColors.textPrimary,
      );

  static TextStyle get bodyLarge => TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AppColors.textPrimary,
      );

  static TextStyle get bodyMedium => TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AppColors.textSecondary,
      );

  static TextStyle get button => TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.2,
      );
}

class AppTheme {
  static ThemeData get lightTheme => _build(AppPalette.light, Brightness.light);
  static ThemeData get darkTheme => _build(AppPalette.dark, Brightness.dark);

  /// الثيم بلون الفرع الحالي، حتى تتبع عناصر Material الافتراضية (قائمة السحب،
  /// الفواصل، لون التحديد) الفرع بدل أن تبقى على لون غنيمة.
  static ThemeData get branchTheme => _build(
        ThemeController.instance.palette,
        ThemeController.instance.isDark ? Brightness.dark : Brightness.light,
      );

  static ThemeData _build(AppPalette p, Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: p.primary,
        onPrimary: Colors.white,
        secondary: p.secondary,
        onSecondary: Colors.white,
        error: Color(0xFFD32F2F),
        onError: Colors.white,
        surface: p.surface,
        onSurface: p.textPrimary,
      ),
      scaffoldBackgroundColor: p.background,
      textTheme: TextTheme(
        displayLarge: AppTextStyles.h1,
        displayMedium: AppTextStyles.h2,
        displaySmall: AppTextStyles.h3,
        bodyLarge: AppTextStyles.bodyLarge,
        bodyMedium: AppTextStyles.bodyMedium,
        labelLarge: AppTextStyles.button,
      ),
      fontFamily: AppTextStyles.fontFamily,
      dividerColor: p.divider,
      // الشكل الافتراضي لكل رسائل التطبيق: بطاقة عائمة بلون الفرع بدل الشريط الأسود.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 8,
        backgroundColor: AppColors.primary,
        actionTextColor: Colors.white,
        insetPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        dismissDirection: DismissDirection.horizontal,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        contentTextStyle: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 13,
          height: 1.5,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      splashColor: p.primary.withValues(alpha: 0.08),
      highlightColor: p.primary.withValues(alpha: 0.06),
    );
  }
}
