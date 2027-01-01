import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'firebase_web_options.dart';
import 'services/notification_service.dart';
import 'services/push_service.dart';

/// تهيئة فايربيس خارج مسار أول رسم.
///
/// على الويب تُحمَّل حزمة Firebase من www.gstatic.com، وقد يتأخر هذا التحميل
/// أو يُحجب على بعض الشبكات. لو انتظرناه قبل runApp بقيت الصفحة بيضاء بلا
/// نهاية، لذلك نبدأه في الخلفية ولا نحجب واجهة التطبيق عليه.
Future<void>? _boot;

/// يبدأ التهيئة مرة واحدة ويعيد نفس المستقبل في كل نداء.
Future<void> ensureFirebase() => _boot ??= _boot0();

Future<void> _boot0() async {
  try {
    if (kIsWeb) {
      await Firebase.initializeApp(options: FirebaseWebOptions.current)
          .timeout(const Duration(seconds: 25));
    } else {
      await Firebase.initializeApp().timeout(const Duration(seconds: 25));
    }
  } catch (_) {
    return;
  }
  if (kIsWeb) {
    // جلسة Google تبقى محفوظة بين الزيارات، فلا يعيد تسجيل الدخول كل مرة.
    try {
      await FirebaseAuth.instance
          .setPersistence(Persistence.LOCAL)
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }
  // الإشعارات والدفع غير مفعّلة على الويب: تحتاج service worker ولا نستخدمه.
  if (kIsWeb) return;
  try {
    await NotificationService.instance.init();
    await NotificationService.instance.requestPermission();
    await PushService.register(app: 'client', role: 'customer');
  } catch (_) {}
}
