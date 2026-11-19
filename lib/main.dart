import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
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
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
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