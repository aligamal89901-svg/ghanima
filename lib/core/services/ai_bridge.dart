import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/cart/cart_controller.dart';
import '../../features/orders/orders_controller.dart';
import '../../features/drivers/drivers_controller.dart';

class AiBridge {
  static final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
  static CartController? cart;
  static DriversController? drivers;
  static OrdersController? _orders;
  static OrdersController get orders => _orders ??= OrdersController();

  /// 'nav' = زر وسط الشريط السفلي يفتح صفحة كاملة (الافتراضي)
  /// 'float' = زر عائم يفتح شريطاً مصغراً (يُفعّل من الإعدادات)
  static final ValueNotifier<String> mode = ValueNotifier<String>('nav');

  static Future<void> loadMode() async {
    final p = await SharedPreferences.getInstance();
    mode.value = p.getString('ai_mode') ?? 'nav';
  }

  static Future<void> setMode(String m) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('ai_mode', m);
    mode.value = m;
  }
}