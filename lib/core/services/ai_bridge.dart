import 'package:flutter/material.dart';
import '../../features/cart/cart_controller.dart';
import '../../features/orders/orders_controller.dart';
import '../../features/drivers/drivers_controller.dart';

class AiBridge {
  static final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);
  static CartController? cart;
  static DriversController? drivers;
  static OrdersController? _orders;
  static OrdersController get orders => _orders ??= OrdersController();
}