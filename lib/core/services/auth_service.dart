import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';

/// هوية العميل.
///
/// هذه النسخة لا تشحن مكتبة firebase_auth بعد (تعذّر حلها في بيئة البناء)،
/// لذلك كل شيء مفتوح كما كان: الزائر يطلب ويضيف للمفضلة ويستخدم غنّوم.
/// لما نضيف المكتبة ونفعّل تسجيل الدخول، نعيد نفس الواجهة هنا فقط:
/// available يصير true، و isGuest يمنع الطلب/المفضلة/غنّوم عن الزائر.
class AuthService {
  AuthService._();

  static const bool available = false;

  static const bool signedIn = false;

  /// مفتاح الإطلاق: يبقى مطفأً حتى يعمل دخول Google فعلاً على الموقع.
  static const bool requireAccount = false;

  static bool get gateActive => available && requireAccount;

  static bool get isGuest => gateActive && !signedIn;

  static String get displayName => 'ضيف';

  static Future<bool> signInWithGoogle(BuildContext context) async {
    AppToast.show(
      context,
      'تسجيل الدخول بحساب Google قيد التجهيز — تقدر تتابع الآن كضيف.',
      kind: ToastKind.info,
    );
    return false;
  }

  static Future<void> signOut() async {}
}

/// بوابة الإجراءات المحجوبة عن الزائر.
class SignInGate {
  SignInGate._();

  /// يرجع true إذا كان الإجراء مسموحاً. البوابة مفتوحة في هذه النسخة.
  static Future<bool> require(BuildContext context, String action) async {
    if (!AuthService.isGuest) return true;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.lock_outline_rounded, color: AppColors.primary, size: 30),
              const SizedBox(height: 10),
              Text(
                '$action يحتاج حساب',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(c).pop(),
                child: Text('لاحقاً', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
    return !AuthService.isGuest;
  }
}
