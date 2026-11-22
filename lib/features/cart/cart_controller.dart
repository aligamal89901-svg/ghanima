import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/push_service.dart';
import '../../core/services/supabase_service.dart';
import '../home/data/models/product.dart';

class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});
}

class CartController extends ChangeNotifier {
  final List<CartItem> _items = [];

  String? _familyId;
  String? _familyCode;
  bool _familyOwner = false;
  StreamSubscription? _famSub;
  final Map<String, Map<String, dynamic>> _famByProduct = {};

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get totalCount => _items.fold(0, (sum, item) => sum + item.quantity);
  double get totalPrice => _items.fold(0, (sum, item) => sum + item.product.price * item.quantity);

  bool get isFamily => _familyId != null;
  String? get familyCode => _familyCode;
  bool get familyOwner => _familyOwner;
  int get familyParticipants => <String>{for (final r in _famByProduct.values) (r['added_by'] ?? '') as String}.where((x) => x.isNotEmpty).length;

  int quantityOf(Product product) {
    final item = _items.where((i) => i.product.id == product.id).firstOrNull;
    return item?.quantity ?? 0;
  }

  Product _productFromRow(Map<String, dynamic> row) {
    final id = (row['product_id'] ?? '') as String;
    final hit = SupabaseService.cachedProducts.where((p) => p.id == id).toList();
    if (hit.isNotEmpty) return hit.first;
    return Product(
      id: id,
      name: (row['name'] ?? '') as String,
      price: ((row['price'] ?? 0) as num).toDouble(),
      unit: (row['unit'] ?? '') as String,
      categoryId: '',
      description: '',
    );
  }

  Future<void> startFamily({required String id, required String code, required bool owner}) async {
    await leaveFamily(silent: true);
    _familyId = id;
    _familyCode = code;
    _familyOwner = owner;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('family_id', id);
    await prefs.setString('family_code', code);
    await prefs.setBool('family_owner', owner);
    _famSub = SupabaseService.client
        .from('family_cart_items')
        .stream(primaryKey: ['id'])
        .eq('cart_id', id)
        .listen((rows) {
      _famByProduct.clear();
      _items.clear();
      for (final r in rows) {
        final m = Map<String, dynamic>.from(r);
        _famByProduct[(m['product_id'] ?? '') as String] = m;
        _items.add(CartItem(product: _productFromRow(m), quantity: ((m['qty'] ?? 1) as num).toInt()));
      }
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> restoreFamily() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('family_id');
    final code = prefs.getString('family_code');
    final owner = prefs.getBool('family_owner') ?? false;
    if (id != null && code != null) {
      await startFamily(id: id, code: code, owner: owner);
    }
  }

  Future<void> leaveFamily({bool silent = false}) async {
    _famSub?.cancel();
    _famSub = null;
    _familyId = null;
    _familyCode = null;
    _familyOwner = false;
    _famByProduct.clear();
    _items.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('family_id');
    await prefs.remove('family_code');
    await prefs.remove('family_owner');
    if (!silent) notifyListeners();
  }

  void add(Product product) => addQuantity(product, 1);

  void addQuantity(Product product, int quantity) {
    if (quantity <= 0) return;
    if (isFamily) {
      _familyAdd(product, quantity);
      return;
    }
    final item = _items.where((i) => i.product.id == product.id).firstOrNull;
    if (item == null) {
      _items.add(CartItem(product: product, quantity: quantity));
    } else {
      item.quantity += quantity;
    }
    notifyListeners();
  }

  Future<void> _familyAdd(Product product, int quantity) async {
    final c = SupabaseService.client;
    final me = await PushService.deviceId();
    final existing = _famByProduct[product.id];
    if (existing != null) {
      final newQty = ((existing['qty'] ?? 0) as num).toInt() + quantity;
      await c.from('family_cart_items').update({'qty': newQty}).eq('id', existing['id'] as String);
    } else {
      await c.from('family_cart_items').insert({
        'cart_id': _familyId,
        'product_id': product.id,
        'name': product.name,
        'price': product.price,
        'unit': product.unit,
        'qty': quantity,
        'added_by': me,
      });
    }
  }

  void decrease(Product product) {
    if (isFamily) {
      _familyDecrease(product);
      return;
    }
    final item = _items.where((i) => i.product.id == product.id).firstOrNull;
    if (item == null) return;
    if (item.quantity <= 1) {
      _items.remove(item);
    } else {
      item.quantity -= 1;
    }
    notifyListeners();
  }

  Future<void> _familyDecrease(Product product) async {
    final existing = _famByProduct[product.id];
    if (existing == null) return;
    final q = ((existing['qty'] ?? 0) as num).toInt();
    final c = SupabaseService.client;
    if (q <= 1) {
      await c.from('family_cart_items').delete().eq('id', existing['id'] as String);
    } else {
      await c.from('family_cart_items').update({'qty': q - 1}).eq('id', existing['id'] as String);
    }
  }

  void clear() {
    if (isFamily) {
      if (_familyOwner) {
        SupabaseService.client.from('family_cart_items').delete().eq('cart_id', _familyId!);
      }
      return;
    }
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _famSub?.cancel();
    super.dispose();
  }
}