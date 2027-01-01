import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../core/services/supabase_service.dart';
import '../cart/cart_controller.dart';
import 'data/models/order_model.dart';

class OrdersController extends ChangeNotifier {
  final List<OrderModel> _orders = [];
  final Set<String> _dismissedIds = {};
  Timer? _pollTimer;

  OrdersController() {
    _bootstrap();
    _startPolling();
  }

  Future<void> _bootstrap() async {
    try {
      final orders = await SupabaseService.fetchMyOrders();
      _orders.clear();
      _orders.addAll(orders.where((o) => !_dismissedIds.contains(o.id)));
      notifyListeners();
    } catch (e) {
      debugPrint('Load orders error: $e');
    }
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(Duration(seconds: 20), (_) async {
      try {
        final fresh = await SupabaseService.fetchMyOrders();
        final filtered = fresh.where((o) => !_dismissedIds.contains(o.id)).toList();
        bool changed = filtered.length != _orders.length;
        if (!changed) {
          for (int i = 0; i < filtered.length && i < _orders.length; i++) {
            if (filtered[i].status != _orders[i].status || filtered[i].id != _orders[i].id) {
              changed = true;
              break;
            }
          }
        }
        if (changed) {
          _orders.clear();
          _orders.addAll(filtered);
          notifyListeners();
        }
      } catch (e) {
        debugPrint('Poll orders error: $e');
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  List<OrderModel> get orders => List.unmodifiable(_orders);
  int get count => _orders.length;

  OrderModel placeOrder({
    required List<CartItem> items,
    required double total,
    required String customerName,
    required String customerPhone,
    required String pickupLabel,
    String? note,
    double? latitude,
    double? longitude,
    String? customAddress,
    String? driverId, String? paymentMethodId, String? paymentCurrency, String? receiptUrl, String? receiptName, // تمت الإضافة لدعم المندوب
  }) {
    final order = OrderModel(
      id: 'G-${DateTime.now().millisecondsSinceEpoch % 100000}',
      items: [for (final item in items) OrderItem(product: item.product, quantity: item.quantity)],
      total: total,
      createdAt: DateTime.now(),
      customerName: customerName,
      customerPhone: customerPhone,
      pickupLabel: pickupLabel,
      note: note,
      latitude: latitude,
      longitude: longitude,
      customAddress: customAddress,
      driverId: driverId, // تمت الإضافة لدعم المندوب
    );
    _orders.insert(0, order);
    notifyListeners();

    SupabaseService.placeOrder(
      orderId: order.id,
      customerName: customerName,
      customerPhone: customerPhone,
      pickupLabel: pickupLabel,
      note: note,
      total: total,
      items: order.items,
      latitude: latitude,
      longitude: longitude,
      customAddress: customAddress,
      driverId: driverId, // تمت الإضافة لدعم المندوب
      paymentMethodId: paymentMethodId,
      paymentCurrency: paymentCurrency,
      receiptUrl: receiptUrl,
      receiptName: receiptName,
    ).catchError((e) {
      debugPrint('Place order cloud error: $e');
    });

    return order;
  }

  Future<bool> cancelOrder(String orderId) async {
    final order = _orders.where((o) => o.id == orderId).firstOrNull;
    if (order == null || !order.cancellable) return false;
    try {
      final rows = await SupabaseService.client
          .from('orders')
          .update({'status': 'cancelled'})
          .eq('id', orderId)
          .select('id,status');
      if (rows.isEmpty || rows.first['status'] != 'cancelled') return false;
    } catch (_) {
      return false;
    }
    order.status = OrderStatus.cancelled;
    notifyListeners();
    return true;
  }

  void dismissOrder(String orderId) {
    _dismissedIds.add(orderId);
    _orders.removeWhere((o) => o.id == orderId);
    notifyListeners();
  }
}