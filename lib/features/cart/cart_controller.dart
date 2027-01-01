import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/app_messenger.dart';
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
  Timer? _famPoll;
  final Map<String, Map<String, dynamic>> _famByProduct = {};
  String? familyError;
  void clearFamilyError() {
    if (familyError == null) return;
    familyError = null;
    notifyListeners();
  }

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

  int _cartBranchId = 1;
  final Map<int, List<CartItem>> _savedCarts = {};
  void switchBranch(int branchId) {
    if (branchId == _cartBranchId) return;
    _savedCarts[_cartBranchId] = _items.map((e) => CartItem(product: e.product, quantity: e.quantity)).toList();
    _cartBranchId = branchId;
    _items..clear()..addAll((_savedCarts[branchId] ?? []).map((e) => CartItem(product: e.product, quantity: e.quantity)));
    notifyListeners();
  }
  void _rebuildFromRows(List<Map<String, dynamic>> rows) {
    _famByProduct.clear();
    _items.clear();
    for (final m in rows) {
      final pid = (m['product_id'] ?? '') as String;
      _famByProduct[pid] = m;
      _items.add(CartItem(product: _productFromRow(m), quantity: ((m['qty'] ?? 1) as num).toInt()));
    }
    notifyListeners();
  }

  Future<void> _fetchFamily() async {
    final id = _familyId;
    if (id == null) return;
    try {
      final rows = await SupabaseService.client.from('family_cart_items').select().eq('cart_id', id);
      if (_familyId != id) return;
      _rebuildFromRows(List<Map<String, dynamic>>.from(rows));
    } catch (_) {}
  }

  Future<void> startFamily({required String id, required String code, required bool owner}) async {
    await leaveFamily(silent: true);
    // A cart the owner closed must not come back from saved prefs.
    try {
      final row = await SupabaseService.client
          .from('family_carts')
          .select('status')
          .eq('id', id)
          .maybeSingle();
      if (row == null || (row['status'] ?? '') != 'open') {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('family_id');
        await prefs.remove('family_code');
        await prefs.remove('family_owner');
        familyError = 'انتهت هذه السلة المشتركة — أنشئ سلة جديدة';
        notifyListeners();
        return;
      }
    } catch (_) {}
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
      if (_familyId != id) return;
      _rebuildFromRows(List<Map<String, dynamic>>.from(rows));
    });
    _famPoll = Timer.periodic(const Duration(seconds: 20), (_) => _fetchFamily());
    await _fetchFamily();
    notifyListeners();
  }

  Future<void> restoreFamily() async {
    if (_familyId != null) return;
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('family_id');
    final code = prefs.getString('family_code');
    final owner = prefs.getBool('family_owner') ?? false;
    if (id != null && code != null) {
      await startFamily(id: id, code: code, owner: owner);
    }
  }

  Future<void> leaveFamily({bool silent = false}) async {
    final closingId = _familyOwner ? _familyId : null;
    if (closingId != null) {
      // The owner leaving ends the shared cart, so its code stops working.
      try {
        await SupabaseService.client
            .from('family_carts')
            .update({'status': 'closed'}).eq('id', closingId);
      } catch (_) {}
    }
    _famSub?.cancel();
    _famSub = null;
    _famPoll?.cancel();
    _famPoll = null;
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
    if (quantity <= 0 || product.isOutOfStock) return;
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
    final newQty = ((existing?['qty'] ?? 0) as num).toInt() + quantity;

    _famByProduct[product.id] = {
      ...(existing ?? {}),
      'product_id': product.id,
      'name': product.name,
      'price': product.price,
      'unit': product.unit,
      'qty': newQty,
      'added_by': (existing?['added_by'] as String?) ?? me,
    };
    final idx = _items.indexWhere((i) => i.product.id == product.id);
    if (idx == -1) {
      _items.add(CartItem(product: product, quantity: newQty));
    } else {
      _items[idx].quantity = newQty;
    }
    notifyListeners();

    var saved = false;
    for (var attempt = 0; attempt < 2 && !saved; attempt++) {
      try {
        if (existing != null) {
          await c
              .from('family_cart_items')
              .update({'qty': newQty}).eq('id', existing['id'] as String);
        } else {
          await c.from('family_cart_items').upsert(
            {
              'cart_id': _familyId,
              'product_id': product.id,
              'name': product.name,
              'price': product.price,
              'unit': product.unit,
              'qty': newQty,
              'added_by': me,
            },
            onConflict: 'cart_id,product_id',
          );
        }
        saved = true;
      } catch (_) {
        if (attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }
    }
    if (!saved) {
      // Never leave a phantom item on screen: reload what the server really has
      // and tell the user the add did not stick.
      await _fetchFamily();
      familyError = 'تعذر إضافة المنتج للسلة المشتركة — جرّب مرة أخرى';
      notifyListeners();
      showAppMessage(familyError!);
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
    final newQty = q - 1;
    final c = SupabaseService.client;

    if (newQty <= 0) {
      _famByProduct.remove(product.id);
      _items.removeWhere((i) => i.product.id == product.id);
    } else {
      _famByProduct[product.id] = {...existing, 'qty': newQty};
      final idx = _items.indexWhere((i) => i.product.id == product.id);
      if (idx != -1) _items[idx].quantity = newQty;
    }
    notifyListeners();

    try {
      if (newQty <= 0) {
        await c.from('family_cart_items').delete().eq('id', existing['id'] as String);
      } else {
        await c.from('family_cart_items').update({'qty': newQty}).eq('id', existing['id'] as String);
      }
    } catch (_) {
      await _fetchFamily();
    }
  }

  void clear() {
    if (isFamily) {
      if (_familyOwner) {
        _items.clear();
        _famByProduct.clear();
        notifyListeners();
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
    _famPoll?.cancel();
    super.dispose();
  }
}