import 'package:flutter/foundation.dart';
import '../../core/services/supabase_service.dart';
import '../cart/cart_controller.dart';
import 'data/models/order_model.dart';

class OrdersController extends ChangeNotifier {
  final List<OrderModel> _orders = [];

  OrdersController() {
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final orders = await SupabaseService.fetchMyOrders();
      _orders.clear();
      _orders.addAll(orders);
      notifyListeners();
    } catch (e) {
      debugPrint('Load orders error: $e');
    }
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
  }) {
    final order = OrderModel(
      id: 'G-${DateTime.now().millisecondsSinceEpoch % 100000}',
      items: [
        for (final item in items)
          OrderItem(product: item.product, quantity: item.quantity),
      ],
      total: total,
      createdAt: DateTime.now(),
      customerName: customerName,
      customerPhone: customerPhone,
      pickupLabel: pickupLabel,
      note: note,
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
    ).catchError((e) {
      debugPrint('Place order cloud error: $e');
    });

    return order;
  }

  void cancelOrder(String orderId) {
    final order = _orders.where((o) => o.id == orderId).firstOrNull;
    if (order == null || !order.cancellable) return;
    order.status = OrderStatus.cancelled;
    notifyListeners();

    SupabaseService.updateOrderStatus(orderId, 'cancelled').catchError((e) {
      debugPrint('Cancel order cloud error: $e');
    });
  }
}
