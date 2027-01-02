import 'dart:async';

import 'core/firebase_boot.dart';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/services/notification_service.dart';
import 'core/services/push_service.dart';
import 'core/services/ai_bridge.dart';
import 'core/app_constants.dart';
import 'core/services/supabase_service.dart';
import 'core/services/app_messenger.dart';
import 'core/theme/app_theme.dart';
import 'core/deep_link.dart';
import 'features/splash/presentation/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // رابط منتج في عنوان الصفحة (ويب) أو رابط فتح التطبيق (أندرويد).
  DeepLink.captureFromAddressBar();
  if (!kIsWeb) {
    try {
      final links = AppLinks();
      final initial = await links.getInitialLink();
      if (initial != null) DeepLink.capture(initial);
      links.uriLinkStream.listen((uri) {
        if (DeepLink.capture(uri)) DeepLink.openPending();
      });
    } catch (e) {
      debugPrint('deep link init: $e');
    }
  }
  // فايربيس في الخلفية: تحميل حزمته من الشبكة لا يجب أن يمنع ظهور التطبيق.
  unawaited(ensureFirebase());
  try {
    await SupabaseService.initialize().timeout(const Duration(seconds: 15));
    // الكاش المحلي أولاً حتى تظهر المنتجات من أول رسم، والمزامنة تكمل بالخلفية.
    await SupabaseService.hydrateFromDisk();
    SupabaseService.prefetchHomeData();
  await ThemeController.instance.load();
  await AiBridge.loadFab();

  final myDevice = await PushService.deviceId();
  SupabaseService.client
      .channel('client_order_live')
      .onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'orders',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'customer_device_id', value: myDevice),
        callback: (payload) {
          final rec = payload.newRecord;
          final status = rec['status'] ?? '';
          final id = rec['id'] ?? '';
          String label;
          switch (status) {
            case 'reviewing': label = 'طلبك قيد المراجعة الآن'; break;
            case 'preparing': label = 'جاري تجهيز طلبك'; break;
            case 'ready': label = 'طلبك جاهز للاستلام'; break;
            case 'completed': label = 'اكتمل تجهيز طلبك — فاتورتك النهائية وصلت'; break;
            case 'cancelled': label = 'تم إلغاء طلبك'; break;
            default: label = 'تحديث على طلبك';
          }
          NotificationService.instance.show('طلب $id', label);
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'invoices',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'device_id', value: myDevice),
        callback: (payload) {
          NotificationService.instance.show('فاتورتك جاهزة', 'فاتورة الطلب ${payload.newRecord['order_id']} وصلت — افتح فواتيري للحفظ والمشاركة');
        },
      )
      .subscribe();
  } catch (e) {
    debugPrint(e.toString());
  }

  runApp(
    Directionality(
      textDirection: TextDirection.rtl,
      child: Overlay(
        key: ThemeController.overlayKey,
        initialEntries: [
          OverlayEntry(
            builder: (_) => RepaintBoundary(
              key: ThemeController.boundaryKey,
              child: MyApp(),
            ),
          ),
        ],
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, child) => MaterialApp(
        navigatorKey: AiBridge.navKey,
        scaffoldMessengerKey: appMessengerKey,
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.branchTheme,
        darkTheme: AppTheme.branchTheme,
        themeMode: ThemeController.instance.mode,
        // الترتيب الجديد: شاشة البداية ← تسجيل دخول حاضر (مرة واحدة) ←
        // اختيار المحل ← التطبيق. جلسة واحدة تخدم كل المحلات.
        home: SplashScreen(
          cart: AiBridge.cart,
          favorites: AiBridge.favorites,
          drivers: AiBridge.drivers,
        ),
      ),
    );
  }
}
