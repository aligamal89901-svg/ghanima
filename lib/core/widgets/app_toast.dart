import 'package:flutter/material.dart';

import '../services/app_messenger.dart';
import '../theme/app_theme.dart';

/// نوع الرسالة: نجاح (لون الفرع)، خطأ (أحمر)، أو معلومة (بطاقة محايدة).
enum ToastKind { success, error, info }

/// توست موحّد للتطبيق: بطاقة عائمة بحواف دائرية وأيقونة، بلون الفرع،
/// بدل الشريط الأسود الممتد على عرض الشاشة.
class AppToast {
  static const Duration _defaultDuration = Duration(milliseconds: 3400);

  static Color _bg(ToastKind kind) {
    switch (kind) {
      case ToastKind.success:
        return AppColors.primary;
      case ToastKind.error:
        return const Color(0xFFB3261E);
      case ToastKind.info:
        return AppColors.surface;
    }
  }

  static Color _fg(ToastKind kind) =>
      kind == ToastKind.info ? AppColors.textPrimary : Colors.white;

  static IconData _icon(ToastKind kind) {
    switch (kind) {
      case ToastKind.success:
        return Icons.check_rounded;
      case ToastKind.error:
        return Icons.priority_high_rounded;
      case ToastKind.info:
        return Icons.info_outline_rounded;
    }
  }

  /// [bottomInset] يرفع البطاقة فوق شريط سفلي ثابت (سلة، زر شراء...) حتى لا تغطيه.
  static SnackBar build(
    String message, {
    ToastKind kind = ToastKind.info,
    Duration? duration,
    SnackBarAction? action,
    double bottomInset = 14,
  }) {
    final bg = _bg(kind);
    final fg = _fg(kind);
    final iconColor = kind == ToastKind.info ? AppColors.primary : Colors.white;
    final iconBg = kind == ToastKind.info
        ? AppColors.primary.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.18);

    return SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: bg,
      elevation: 8,
      margin: EdgeInsets.fromLTRB(14, 0, 14, bottomInset),
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      duration: duration ?? _defaultDuration,
      dismissDirection: DismissDirection.horizontal,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: kind == ToastKind.info
            ? BorderSide(color: AppColors.divider)
            : BorderSide.none,
      ),
      action: action,
      content: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_icon(kind), size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// يعرض التوست فوق الشاشة الحالية.
  static void show(
    BuildContext context,
    String message, {
    ToastKind kind = ToastKind.info,
    Duration? duration,
    SnackBarAction? action,
    double bottomInset = 14,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(build(
        message,
        kind: kind,
        duration: duration,
        action: action,
        bottomInset: bottomInset,
      ));
  }

  /// نفس التوست لكن من خارج الشجرة (عمل بالخلفية بلا BuildContext).
  static void showGlobal(
    String message, {
    ToastKind kind = ToastKind.info,
    Duration? duration,
  }) {
    final messenger = appMessengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(build(message, kind: kind, duration: duration));
  }
}
