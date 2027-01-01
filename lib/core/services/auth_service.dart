import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../firebase_boot.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';

/// هوية العميل.
///
/// ثلاث حالات:
///  • الدخول غير مُهيّأ أصلاً (لا إعدادات فايربيس) → كل شيء مفتوح كما كان،
///    حتى لا يتعطّل التطبيق قبل أن يجهز تسجيل الدخول.
///  • مُهيّأ ومسجّل الدخول بحساب Google → كل شيء متاح.
///  • مُهيّأ وزائر → يُمنع: إتمام الطلب، المفضلة، ومحادثة غنّوم. السلة تبقى.
class AuthService {
  AuthService._();

  static bool get available {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static User? get user {
    if (!available) return null;
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  static bool get signedIn => user != null;

  /// الاسم المعروض للحساب، أو null للزائر.
  static String? get displayNameOrNull {
    final u = user;
    if (u == null) return null;
    final n = (u.displayName ?? '').trim();
    if (n.isNotEmpty) return n;
    final e = (u.email ?? '').trim();
    if (e.isNotEmpty) return e.split('@').first;
    return 'حسابي';
  }

  /// الجلسة على الويب محفوظة محلياً (Persistence.LOCAL افتراضياً في Firebase)،
  /// لكن currentUser قد يكون فارغاً لحظة الإقلاع حتى تنتهي استعادة الجلسة.
  /// ننتظر تغيّر حالة المصادقة لثوانٍ محدودة ثم نرجع ما لدينا.
  static Future<User?> restoreSession() async {
    try {
      await ensureFirebase().timeout(const Duration(seconds: 6));
    } catch (_) {}
    if (!available) return null;
    try {
      final auth = FirebaseAuth.instance;
      final now = auth.currentUser;
      if (now != null) return now;
      return await auth.authStateChanges().first.timeout(const Duration(seconds: 4));
    } catch (_) {
      try {
        return FirebaseAuth.instance.currentUser;
      } catch (_) {
        return null;
      }
    }
  }

  /// مفتاح الإطلاق: يبقى مطفأً حتى نتأكد أن دخول Google يعمل فعلاً على الموقع،
  /// ثم يُشعل في كوميت مستقل. بدونه قد يُقفل الطلب على الجميع لو كان المزوّد
  /// لسه غير مفعّل في لوحة فايربيس.
  static const bool requireAccount = true;

  /// هل القيود مفعّلة فعلاً الآن؟
  static bool get gateActive => available && requireAccount;

  /// هل هذا زائر مقيّد الآن؟
  static bool get isGuest => gateActive && !signedIn;

  static String get displayName {
    final u = user;
    final name = (u?.displayName ?? '').trim();
    if (name.isNotEmpty) return name;
    final email = (u?.email ?? '').trim();
    if (email.isNotEmpty) return email.split('@').first;
    return 'ضيف';
  }

  /// تسجيل الدخول بحساب Google. يرجع true عند النجاح.
  static Future<bool> signInWithGoogle(BuildContext context) async {
    if (!available) {
      AppToast.show(
        context,
        'تسجيل الدخول غير متوفر في هذه النسخة بعد.',
        kind: ToastKind.info,
      );
      return false;
    }
    try {
      // قد تكون التهيئة ما زالت جارية في الخلفية؛ ننتظرها قبل فتح نافذة Google.
      await ensureFirebase();
      final provider = GoogleAuthProvider();
      // الويب دائماً نافذة منبثقة: signInWithProvider على الويب يعمل بتحويل
      // كامل للصفحة، والتحويل هو ما كان يرجّع الصفحة ويتركها بيضاء على الجوال.
      if (kIsWeb) {
        try {
          await FirebaseAuth.instance.signInWithPopup(provider);
        } on FirebaseAuthException catch (e) {
          if (e.code == 'popup-blocked' || e.code == 'cancelled-popup-request') {
            await FirebaseAuth.instance.signInWithRedirect(provider);
          } else {
            rethrow;
          }
        }
      } else {
        await FirebaseAuth.instance.signInWithProvider(provider);
      }
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      if (context.mounted) {
        AppToast.show(
          context,
          'تعذّر تسجيل الدخول: حاول مرة أخرى.',
          kind: ToastKind.error,
        );
      }
      return false;
    }
  }

  static Future<void> signOut() async {
    if (!available) return;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }
}

/// بوابة الإجراءات المحجوبة عن الزائر.
class SignInGate {
  SignInGate._();

  /// يرجع true إذا كان الإجراء مسموحاً. إذا لا، يفتح ورقة تسجيل الدخول ويرجع false.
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
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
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
              const SizedBox(height: 6),
              Text(
                'سجّل الدخول بحساب Google وتكمل مباشرة. سلتك محفوظة كما هي.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12.5,
                  height: 1.6,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () async {
                  final ok = await AuthService.signInWithGoogle(c);
                  if (ok && c.mounted) Navigator.of(c).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.g_mobiledata_rounded, size: 26),
                label: Text(
                  'تسجيل الدخول بحساب Google',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(c).pop(),
                child: Text(
                  'لاحقاً',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return !AuthService.isGuest;
  }
}
