import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_bridge.dart';

class ChildLock {
  static Future<String?> pin() async => (await SharedPreferences.getInstance()).getString('child_pin');

  static Future<void> setPin(String p) async => (await SharedPreferences.getInstance()).setString('child_pin', p);

  static Future<void> clear() async => (await SharedPreferences.getInstance()).remove('child_pin');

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
        title: const Text('🔒 قفل الحماية'),
        content: TextField(controller: ctrl, obscureText: true, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(hintText: 'الرمز السري')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text == p), child: const Text('تأكيد')),
        ],
      ),
    );
    return ok == true;
  }
}