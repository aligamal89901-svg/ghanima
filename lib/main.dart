import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/services/notification_service.dart';
import 'core/services/push_service.dart';
import 'core/services/ai_bridge.dart';
import 'core/app_constants.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'features/cart/cart_controller.dart';
import 'features/favorites/favorite_controller.dart';
import 'features/drivers/drivers_controller.dart';
import 'features/splash/presentation/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await NotificationService.instance.init();
  await NotificationService.instance.requestPermission();
  await PushService.register(app: 'client', role: 'customer');
  await SupabaseService.initialize();
  await SupabaseService.prefetchHomeData();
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

  final CartController cart = CartController();
  final FavoriteController favorites = FavoriteController();
  final DriversController drivers = DriversController();

  @override
  Widget build(BuildContext context) {
    AiBridge.cart = cart;
    AiBridge.drivers = drivers;
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, child) => MaterialApp(
        navigatorKey: AiBridge.navKey,
        title: AppConstants.storeName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeController.instance.isDark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: SplashScreen(cart: cart, favorites: favorites, drivers: drivers),
      ),
    );
  }
}