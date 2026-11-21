import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/cart/cart_controller.dart';
import '../../features/orders/orders_controller.dart';
import '../../features/drivers/drivers_controller.dart';
import '../../features/favorites/favorite_controller.dart';

class AiBridge {
  static final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

  static final CartController cart = CartController();
  static final FavoriteController favorites = FavoriteController();
  static final DriversController drivers = DriversController();
  static final OrdersController orders = OrdersController();

  static final ValueNotifier<bool> fabEnabled = ValueNotifier<bool>(false);

  static Future<void> loadFab() async {
    final p = await SharedPreferences.getInstance();
    fabEnabled.value = p.getBool('ai_fab_enabled') ?? false;
  }

  static Future<void> setFab(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('ai_fab_enabled', v);
    fabEnabled.value = v;
  }
}