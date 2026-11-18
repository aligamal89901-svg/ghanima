import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'core/services/notification_service.dart';
import 'core/services/push_service.dart';
import 'core/services/ai_bridge.dart';
import 'core/widgets/cart_dock.dart';
import 'core/app_constants.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'features/cart/cart_controller.dart';
import 'features/favorites/favorite_controller.dart';
import 'features/drivers/drivers_controller.dart';
import 'features/orders/orders_controller.dart';
import 'features/ai/agent_overlay.dart';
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
          OverlayEntry(builder: (_) => const AgentOverlay()),
          OverlayEntry(builder: (_) => const CartDock()),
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
  final OrdersController orders = OrdersController();

  @override
  Widget build(BuildContext context) {
    AiBridge.cart = cart;
    AiBridge.orders = orders;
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
        home: SplashScreen(cart: cart, favorites: favorites, drivers: drivers),
      ),
    );
  }
}