import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import 'ai_bridge.dart';

class ChildLock {
  static Future<String?> pin() async => (await SharedPreferences.getInstance()).getString('child_pin');

  static Future<void> setPin(String p) async => (await SharedPreferences.getInstance()).setString('child_pin', p);

  static Future<void> clear() async => (await SharedPreferences.getInstance()).remove('child_pin');

  static Future<bool> verify(String candidate) async {
    final p = await pin();
    return p != null && p.isNotEmpty && p == candidate;
  }

  static Future<bool> guard() async {
    final ctx = AiBridge.navKey.currentContext;
    final p = await pin();
    if (p == null || p.isEmpty) return true;
    if (ctx == null || !ctx.mounted) return true;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: ctx,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Icon(Icons.lock_outline, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Text('قفل الحماية', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        ]),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textPrimary),
          decoration: InputDecoration(hintText: 'الرمز السري', hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('إلغاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(c, ctrl.text == p),
            child: Text('تأكيد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white)),
          ),
        ],
      ),
    );
    return ok == true;
  }
}