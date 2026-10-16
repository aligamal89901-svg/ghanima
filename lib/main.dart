import 'package:flutter/material.dart';
import 'core/app_constants.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'features/cart/cart_controller.dart';
import 'features/favorites/favorite_controller.dart';
import 'features/drivers/drivers_controller.dart';
import 'features/splash/presentation/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  await SupabaseService.prefetchHomeData();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  MyApp({super.key});

  final CartController cart = CartController();
  final FavoriteController favorites = FavoriteController();
  final DriversController drivers = DriversController();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.storeName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: SplashScreen(cart: cart, favorites: favorites, drivers: drivers),
    );
  }
}