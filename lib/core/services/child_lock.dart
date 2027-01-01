import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import 'ai_bridge.dart';

/// قفل حماية الأطفال.
/// لم يعد يستخدم رمزاً يعيّنه المستخدم: يعتمد على بصمة الجوال أو رمز/نمط
/// قفل الجهاز نفسه (LocalAuthentication) — نفس ما يفتح به الجوال.
class ChildLock {
  static const _enabledKey = 'child_lock_device_enabled';
  static const _legacyPinKey = 'child_pin';

  static Future<bool> isEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_enabledKey) ?? false;
  }

  static Future<void> setEnabled(bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_enabledKey, value);
    // رمز قديم من نسخة سابقة لم يعد مستخدماً
    await p.remove(_legacyPinKey);
  }

  /// هل يستطيع هذا الجهاز التحقق (بصمة أو رمز جهاز)؟
  /// على الويب لا يوجد قفل جهاز، فنرجع false.
  static Future<bool> deviceSupports() async {
    try {
      final auth = LocalAuthentication();
      if (await auth.isDeviceSupported()) return true;
      return await auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  /// يطلب من النظام التحقق: بصمة أو رمز الجهاز حسب إعداد الجوال.
  /// يرجع true فقط عند تحقق ناجح.
  static Future<bool> authenticate(
    BuildContext context, {
    String reason = 'تأكيد الهوية لفتح قفل حماية الأطفال',
  }) async {
    final auth = LocalAuthentication();
    try {
      return await auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false, // يسمح أيضاً برمز/نمط قفل الجهاز
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } on PlatformException catch (e) {
      debugPrint('ChildLock auth error: ${e.code} ${e.message}');
      return false;
    } catch (e) {
      debugPrint('ChildLock auth error: $e');
      return false;
    }
  }

  /// الحارس: يرجع true إذا كان القفل مطفيًا أو تم التحقق بنجاح.
  static Future<bool> guard() async {
    if (!await isEnabled()) return true;
    final ctx = AiBridge.navKey.currentContext;
    if (ctx == null || !ctx.mounted) return true;

    if (!await deviceSupports()) {
      // لا يوجد قفل جهاز على هذه المنصة (الويب): لا نعطّل التطبيق،
      // ننبّه فقط أن القفل يعمل من الجوال.
      if (ctx.mounted) {
        await showDialog<void>(
          context: ctx,
          builder: (c) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(children: [
              Icon(Icons.fingerprint, color: AppColors.primary, size: 22),
              const SizedBox(width: 8),
              Text('قفل حماية الأطفال', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            ]),
            content: Text(
              'هذا الجهاز لا يدعم التحقق ببصمة أو رمز الجهاز. القفل يعمل من تطبيق الجوال.',
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary, height: 1.6),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: Text('حسناً', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary))),
            ],
          ),
        );
      }
      return true;
    }

    if (!ctx.mounted) return false;
    final messenger = ScaffoldMessenger.of(ctx);
    final ok = await authenticate(ctx, reason: 'تحقق بهويتك (بصمة أو رمز الجهاز) لإتمام الطلب');
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text('لم يتم التحقق — أُلغي الطلب.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white)),
        ),
      );
    }
    return ok;
  }
}
