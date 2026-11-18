import 'package:flutter/material.dart';
import '../services/ai_bridge.dart';
import '../services/cart_adapter.dart';
import '../services/feature_service.dart';
import '../services/supabase_service.dart';
import '../../features/cart/presentation/screens/cart_screen.dart';
import '../../features/home/data/models/product.dart';

class CartDock extends StatefulWidget {
  const CartDock({super.key});
  @override
  State<CartDock> createState() => _CartDockState();
}

class _CartDockState extends State<CartDock> {
  Map<String, dynamic>? _open;

  @override
  void initState() {
    super.initState();
    _refreshOpen();
    AiBridge.cart?.addListener(_onCart);
  }

  void _onCart() {
    if (mounted) setState(() {});
  }

  Future<void> _refreshOpen() async {
    try {
      final o = await FeatureService.openOrder();
      if (mounted) setState(() => _open = o);
    } catch (_) {}
  }

  @override
  void dispose() {
    AiBridge.cart?.removeListener(_onCart);
    super.dispose();
  }

  void _openCart() {
    final cart = AiBridge.cart;
    final orders = AiBridge.orders;
    final drivers = AiBridge.drivers;
    if (cart == null || orders == null || drivers == null) return;
    AiBridge.navKey.currentState?.push(MaterialPageRoute(
      builder: (_) => CartScreen(cart: cart, orders: orders, drivers: drivers),
    ));
  }

  Future<void> _reorderSheet() async {
    final orders = await FeatureService.lastOrders();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('⚡ إعادة طلب فوري', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
          if (orders.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('لا توجد طلبات سابقة')),
          for (final o in orders)
            ListTile(
              leading: const Icon(Icons.receipt_long_rounded),
              title: Text('طلب ${o['id']}'),
              subtitle: Text('${o['total']} ر.ي — ${o['status']}'),
              trailing: FilledButton.tonal(
                onPressed: () async {
                  final items = await FeatureService.orderItems(o['id'] as String);
                  final cart = AiBridge.cart;
                  if (cart != null) {
                    for (final it in items) {
                      CartAdapter.add(cart, FeatureService.productFromRow(it), (it['quantity'] as num).toInt());
                    }
                  }
                  if (c.mounted) Navigator.pop(c);
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ أُضيفت عناصر الطلب للسلة')));
                },
                child: const Text('إعادة الطلب'),
              ),
            ),
          const SizedBox(height: 10),
        ]),
      ),
    );
  }

  Future<void> _forgotSheet() async {
    final o = _open;
    if (o == null) return;
    final ctrl = TextEditingController();
    List<Product> results = SupabaseService.cachedProducts.take(20).toList();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (c) => StatefulBuilder(builder: (c, setS) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: SizedBox(height: MediaQuery.of(c).size.height * 0.6, child: Column(children: [
          Padding(padding: const EdgeInsets.all(14), child: Text('🧠 نسيت غرضاً؟ ألحقه بطلب ${o['id']}', style: const TextStyle(fontWeight: FontWeight.w800))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'ابحث عن المنتج...', prefixIcon: Icon(Icons.search)), onChanged: (v) => setS(() => results = SupabaseService.cachedProducts.where((p) => p.name.contains(v)).take(20).toList()))),
          Expanded(child: ListView(children: [
            for (final p in results)
              ListTile(dense: true, title: Text(p.name), subtitle: Text('${p.price} ر.ي'), trailing: IconButton(icon: const Icon(Icons.add_circle_rounded), onPressed: () async {
                await FeatureService.attachItem(o['id'] as String, {'id': p.id, 'name': p.name, 'price': p.price}, 1);
                if (c.mounted) Navigator.pop(c);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ أُلحق الغرض بالطلب وظهر عند المجهز فوراً')));
                _refreshOpen();
              })),
          ])),
        ])),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = AiBridge.cart;
    if (cart == null) return const SizedBox.shrink();
    final total = CartAdapter.total(cart);
    final count = CartAdapter.count(cart);
    final theme = Theme.of(context);
    return Positioned(
      left: 0, right: 0, bottom: 62,
      child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_open != null)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Material(
            elevation: 6, borderRadius: BorderRadius.circular(30), color: Colors.amber.shade700,
            child: InkWell(borderRadius: BorderRadius.circular(30), onTap: _forgotSheet, child: const Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8), child: Text('🧠 نسيت غرضاً؟ ألحقه بطلبك', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)))),
          )),
        Material(
          elevation: 10, borderRadius: BorderRadius.circular(30),
          color: theme.primaryColor,
          shadowColor: theme.primaryColor.withOpacity(0.5),
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: _openCart,
            onLongPress: _reorderSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), gradient: LinearGradient(colors: [theme.primaryColor, theme.primaryColor.withOpacity(0.75)])),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.shopping_basket_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text('$count صنف', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                Container(width: 1, height: 16, color: Colors.white38, margin: const EdgeInsets.symmetric(horizontal: 10)),
                Text('${total.toStringAsFixed(0)} ر.ي', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
              ]),
            ),
          ),
        ),
      ])),
    );
  }
}