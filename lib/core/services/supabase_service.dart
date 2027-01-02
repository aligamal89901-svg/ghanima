import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../branch_service.dart';
import '../../features/home/data/models/offer.dart';
import '../../features/home/data/models/product.dart';
import '../../features/orders/data/models/order_model.dart';
import '../../features/store_info/data/models/store_info.dart';
import 'child_lock.dart';
import 'push_service.dart';

class SupabaseService {
  static const String _url = 'https://vulfjjlptgzbqiuxwpij.supabase.co';
  static const String _anonKey = 'sb_publishable_C4RQAuxR_D2KsNTHo6vaJQ_Jlyqf_fM';

  static late final SupabaseClient client;

  static List<Product> cachedProducts = [];
  static List<Offer> cachedOffers = [];
  static bool homeLoaded = false;

  // الكتالوج محفوظ كصفوف خام: أول تحميل كامل، وبعدها ندمج التغييرات (delta) بس.
  static List<Map<String, dynamic>> _productRows = [];
  static List<Map<String, dynamic>> _offerRows = [];
  static int? _productsCacheBranch;
  static DateTime? _productsCacheAt;
  static String? _productsSyncToken;
  static String? _offersSyncToken;
  static bool _syncInFlight = false;

  /// الأعمدة اللي تحتاجها الواجهة فقط (بدون description وأي شي غير مستخدم).
  static const String _productColumns =
      'id,name,price,unit,category_id,description,image_url,images,videos,is_out_of_stock,is_hidden,updated_at,created_at';
  static const String _offerColumns =
      'id,title,subtitle,badge,discount_percent,category_id,color_start,color_end,end_at,card_type,branch_id,image_url,updated_at';

  static Future<void> initialize() async {
    await Supabase.initialize(url: _url, publishableKey: _anonKey);
    client = Supabase.instance.client;
  }

  /// يعبّي الذاكرة من آخر نسخة محفوظة على الجهاز قبل أول رسم، بدون أي طلب شبكة.
  static Future<void> hydrateFromDisk() async {
    final branch = BranchService.selectedId;
    try {
      final prefs = await SharedPreferences.getInstance();
      _productsCacheBranch = branch;
      final raw = prefs.getString('products_rows_v3_$branch');
      final at = prefs.getInt('products_cache_at_$branch');
      if (raw != null) {
        _productRows = List<Map<String, dynamic>>.from(
            (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e as Map)));
        _sortRows(_productRows);
        cachedProducts = _productRows.where(_visibleRow).map(_productFromRow).toList();
        _productsCacheAt = at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
        final pToken = prefs.getString('products_sync_$branch');
        _productsSyncToken = (pToken == null || pToken.isEmpty) ? null : pToken;
        homeLoaded = true;
      }
      final oraw = prefs.getString('offers_rows_v1_$branch');
      if (oraw != null) {
        _offerRows = List<Map<String, dynamic>>.from(
            (jsonDecode(oraw) as List).map((e) => Map<String, dynamic>.from(e as Map)));
        cachedOffers = _offersFromRows(_offerRows);
        final oToken = prefs.getString('offers_sync_$branch');
        _offersSyncToken = (oToken == null || oToken.isEmpty) ? null : oToken;
        homeLoaded = true;
      }
    } catch (e) {
      debugPrint('Hydrate error: $e');
    }
  }

  /// مزامنة أولية عند الإقلاع (تحميل من القرص ثم دمج التغييرات).
  static Future<void> prefetchHomeData() async {
    await hydrateFromDisk();
    await syncAll();
  }

  /// عند تبديل الفرع: نفضي الذاكرة ونحمّل كاش الفرع الجديد ثم نزامن.
  static Future<void> switchToBranch(int branchId) async {
    if (_productsCacheBranch == branchId) return;
    _productRows = [];
    _offerRows = [];
    cachedProducts = [];
    cachedOffers = [];
    _productsSyncToken = null;
    _offersSyncToken = null;
    _productsCacheAt = null;
    _productsCacheBranch = null;
    homeLoaded = false;
    await hydrateFromDisk();
    await syncAll(full: true);
  }

  static bool _visibleRow(Map<String, dynamic> r) =>
      r['is_hidden'] != true && (r['image_url'] ?? '').toString().trim().isNotEmpty;

  static void _sortRows(List<Map<String, dynamic>> rows) {
    rows.sort((a, b) => (b['created_at'] ?? '').toString().compareTo((a['created_at'] ?? '').toString()));
  }

  static String? _maxUpdatedAt(List<Map<String, dynamic>> rows) {
    String? max;
    for (final r in rows) {
      final v = (r['updated_at'] ?? '').toString();
      if (v.isNotEmpty && (max == null || v.compareTo(max) > 0)) max = v;
    }
    return max;
  }

  static Product _productFromRow(Map<String, dynamic> r) => Product(
        id: r['id'] as String,
        name: r['name'] as String,
        price: double.parse(r['price'].toString()),
        unit: (r['unit'] as String?) ?? '',
        categoryId: (r['category_id'] as String?) ?? '',
        description: (r['description'] as String?) ?? '',
        imageUrl: r['image_url'] as String?,
        isOutOfStock: r['is_out_of_stock'] == true,
        images: _mediaList(r['images']),
        videos: _mediaList(r['videos']),
      );

  static List<Offer> _offersFromRows(List<Map<String, dynamic>> rows) {
    final now = DateTime.now();
    return [
      for (final r in rows)
        if (DateTime.parse(r['end_at'] as String).isAfter(now))
          Offer(
            id: r['id'] as String,
            title: r['title'] as String,
            subtitle: (r['subtitle'] as String?) ?? '',
            badge: (r['badge'] as String?) ?? '',
            discountPercent: (r['discount_percent'] as num).toInt(),
            categoryId: r['category_id'] as String,
            colorStart: Color((r['color_start'] as num).toInt()),
            colorEnd: Color((r['color_end'] as num).toInt()),
            endAt: DateTime.parse(r['end_at'] as String),
            cardType: (r['card_type'] as String?) ?? 'text',
            branchId: (r['branch_id'] as num?)?.toInt() ?? BranchService.selectedId,
            imageUrl: r['image_url'] as String?,
          ),
    ];
  }

  static Future<void> _saveProducts(int branch) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('products_rows_v3_$branch', jsonEncode(_productRows));
      await prefs.setInt('products_cache_at_$branch', (_productsCacheAt ?? DateTime.now()).millisecondsSinceEpoch);
      await prefs.setString('products_sync_$branch', _productsSyncToken ?? '');
    } catch (_) {}
  }

  /// مزامنة المنتجات: تحميل كامل أول مرة، وبعدها أسطر changed-since فقط.
  /// ترجع true فقط لما يتغير الكتالوج فعلاً.
  static Future<bool> syncProducts({bool full = false}) async {
    if (_syncInFlight) return false;
    final branch = BranchService.selectedId;
    final token = _productsSyncToken;
    final needFull = full || token == null || _productRows.isEmpty || _productsCacheBranch != branch;
    if (!needFull) {
      final lastAt = _productsCacheAt;
      if (lastAt != null && DateTime.now().difference(lastAt) < const Duration(seconds: 30)) return false;
    }
    _syncInFlight = true;
    try {
      final fetched = <Map<String, dynamic>>[];
      for (var from = 0; ; from += 1000) {
        var query = client
            .from('products')
            .select(_productColumns)
            .or('branch_id.eq.$branch,branch_id.eq.0');
        if (!needFull) query = query.gt('updated_at', token);
        final page = await query.order('updated_at', ascending: true).range(from, from + 999);
        final rows = List<Map<String, dynamic>>.from(page);
        fetched.addAll(rows);
        if (rows.length < 1000) break;
      }
      if (needFull) {
        _productRows = fetched;
        _productsCacheBranch = branch;
      } else {
        if (fetched.isEmpty) {
          _productsCacheAt = DateTime.now();
          await _saveProducts(branch);
          return false;
        }
        final byId = {for (final r in _productRows) r['id'] as String: r};
        for (final r in fetched) {
          byId[r['id'] as String] = r;
        }
        _productRows = byId.values.toList();
      }
      _sortRows(_productRows);
      final maxAt = _maxUpdatedAt(fetched);
      if (maxAt != null && (token == null || maxAt.compareTo(token) > 0)) _productsSyncToken = maxAt;
      _productsCacheAt = DateTime.now();
      cachedProducts = _productRows.where(_visibleRow).map(_productFromRow).toList();
      homeLoaded = true;
      await _saveProducts(branch);
      return true;
    } catch (e) {
      debugPrint('Products sync error: $e');
      return false;
    } finally {
      _syncInFlight = false;
    }
  }

  /// نفس الفكرة للعروض (جدول صغير، بس ندمج التغييرات كذلك).
  static Future<bool> syncOffers({bool full = false}) async {
    final branch = BranchService.selectedId;
    final token = _offersSyncToken;
    final needFull = full || token == null || _offerRows.isEmpty;
    try {
      final List<Map<String, dynamic>> fetched;
      var query = client.from('offers').select(_offerColumns).eq('branch_id', branch);
      if (!needFull) query = query.gt('updated_at', token);
      fetched = List<Map<String, dynamic>>.from(await query);
      if (needFull) {
        _offerRows = fetched;
      } else {
        if (fetched.isEmpty) return false;
        final byId = {for (final r in _offerRows) r['id'] as String: r};
        for (final r in fetched) {
          byId[r['id'] as String] = r;
        }
        _offerRows = byId.values.toList();
      }
      final maxAt = _maxUpdatedAt(fetched);
      if (maxAt != null && (token == null || maxAt.compareTo(token) > 0)) _offersSyncToken = maxAt;
      cachedOffers = _offersFromRows(_offerRows);
      homeLoaded = true;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('offers_rows_v1_$branch', jsonEncode(_offerRows));
        await prefs.setString('offers_sync_$branch', _offersSyncToken ?? '');
      } catch (_) {}
      return true;
    } catch (e) {
      debugPrint('Offers sync error: $e');
      return false;
    }
  }

  /// مزامنة الاثنين. ترجع true لو تغيّر شي يستاهل إعادة رسم.
  static Future<bool> syncAll({bool full = false}) async {
    final productsChanged = await syncProducts(full: full);
    final offersChanged = await syncOffers(full: full);
    return productsChanged || offersChanged;
  }

  /// متوافق مع بقية الشاشات: ترجع الكتالوج بعد المزامنة.
  static Future<List<Product>> fetchProducts({bool forceRefresh = false}) async {
    await syncProducts(full: forceRefresh);
    return cachedProducts;
  }

  /// منتج واحد بمعرّفه — يُستخدم لروابط المنتجات المشاركة، حتى لو كان
  /// المنتج في محل غير المحل المفتوح الآن.
  static Future<Product?> productById(String id) async {
    for (final p in cachedProducts) {
      if (p.id == id) return p;
    }
    for (final r in _productRows) {
      if ((r['id'] ?? '').toString() == id) return _productFromRow(r);
    }
    try {
      final row = await client
          .from('products')
          .select()
          .eq('id', id)
          .maybeSingle();
      if (row == null) return null;
      return _productFromRow(Map<String, dynamic>.from(row));
    } catch (e) {
      debugPrint('productById error: $e');
      return null;
    }
  }

  static Future<List<Offer>> fetchOffers() async {
    await syncOffers(full: false);
    return cachedOffers;
  }

  static Future<List<Map<String, dynamic>>> fetchDrivers() async {
    final response = await client.from('drivers').select().or('branch_id.eq.${BranchService.selectedId},branch_id.eq.0').order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<Map<String, dynamic>?> fetchDriverById(String id) async {
    final response = await client.from('drivers').select().eq('id', id).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }

  static Future<Map<String, dynamic>?> fetchOrderById(String id) async {
    final response = await client.from('orders').select().eq('id', id).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }

  static Future<Map<String, dynamic>?> fetchDeliveryByOrder(String orderId) async {
    final response = await client.from('deliveries').select().eq('order_id', orderId).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }

  static Future<Map<String, dynamic>?> fetchDeliveryById(String id) async {
    final response = await client.from('deliveries').select().eq('id', id).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }

  static Future<List<Map<String, dynamic>>> fetchMessages(String deliveryId) async {
    final response = await client.from('messages').select().eq('delivery_id', deliveryId).order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<void> sendMessage({
    required String deliveryId,
    required String senderType,
    required String senderName,
    required String message,
  }) async {
    await client.from('messages').insert({
      'delivery_id': deliveryId,
      'sender_type': senderType,
      'sender_name': senderName,
      'message': message,
    });
  }

  static Future<void> endDeliverySession(String deliveryId) async {
    await client.from('deliveries').update({
      'chat_enabled': false,
      'status': 'delivered',
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', deliveryId);
  }

  static Future<void> placeOrder({
    required String orderId,
    required String customerName,
    required String customerPhone,
    required String pickupLabel,
    String? note,
    required double total,
    required List<OrderItem> items,
    double? latitude,
    double? longitude,
    String? customAddress,
    String? driverId, String? paymentMethodId, String? paymentCurrency, String? receiptUrl, String? receiptName,
  }) async {
    if (!await ChildLock.guard()) throw Exception('تم إلغاء الطلب بواسطة قفل الحماية');
    final deviceId = await PushService.deviceId();
    final orderRow = <String, dynamic>{
      'id': orderId,
      'branch_id': BranchService.selectedId,
        'customer_name': customerName,
      'customer_phone': customerPhone,
      'pickup_label': pickupLabel,
      'note': note,
      'total': total,
      'status': 'received',
      'created_at': DateTime.now().toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'custom_address': customAddress,
      'driver_id': driverId, 'payment_method_id': paymentMethodId, 'payment_currency': paymentCurrency, 'receipt_url': receiptUrl, 'receipt_name': receiptName, 'payment_status': receiptUrl == null ? 'pending' : 'receipt_review',
      'customer_device_id': deviceId,
    };
    await client.from('orders').insert(orderRow);

    final itemRows = [
      for (final item in items)
        {
          'order_id': orderId,
          'product_id': item.product.id,
          'product_name': item.product.name,
          'product_price': item.product.price,
          'quantity': item.quantity,
        },
    ];
    if (itemRows.isNotEmpty) await client.from('order_items').insert(itemRows);
  }

  static Future<List<OrderModel>> fetchMyOrders() async {
    final deviceId = await PushService.deviceId();
    final response = await client
        .from('orders')
        .select()
        .eq('customer_device_id', deviceId)
        .order('created_at', ascending: false);
    final rows = List<Map<String, dynamic>>.from(response);
    final myIds = [for (final r in rows) r['id'] as String];
    final itemRows = myIds.isEmpty
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(
            await client.from('order_items').select('id,order_id,product_id,product_name,product_price,quantity').inFilter('order_id', myIds));
    final byOrder = <String, List<Map<String, dynamic>>>{};
    for (final r in itemRows) {
      final key = r['order_id'] as String;
      byOrder.putIfAbsent(key, () => []).add(r);
    }

    return [
      for (final row in rows)
        OrderModel(
          id: row['id'] as String,
          items: [
            for (final r in (byOrder[row['id']] ?? const []))
              OrderItem(
                product: Product(
                  id: (r['product_id'] as String?) ?? '',
                  name: (r['product_name'] as String?) ?? '',
                  price: double.parse(r['product_price'].toString()),
                  unit: '',
                  categoryId: '',
                  description: '',
                ),
                quantity: (r['quantity'] as num).toInt(),
              ),
          ],
          total: double.parse(row['total'].toString()),
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
          customerName: row['customer_name'] as String,
          customerPhone: row['customer_phone'] as String,
          pickupLabel: row['pickup_label'] as String,
          note: (row['note'] as String?) ?? '',
          latitude: (row['latitude'] as num?)?.toDouble(),
          longitude: (row['longitude'] as num?)?.toDouble(),
          customAddress: row['custom_address'] as String?,
          driverId: row['driver_id'] as String?,
          status: OrderStatus.values.firstWhere(
            (s) => s.name == row['status'],
            orElse: () => OrderStatus.received,
          ),
        ),
    ];
  }

  static Future<StoreInfo?> fetchStoreInfo() async {
    try {
      final response = await client.from('store_settings').select().eq('branch_id', BranchService.selectedId).maybeSingle();
      if (response != null) return StoreInfo.fromRow(response);
    } catch (e) {
      debugPrint('Fetch store info error: $e');
    }
    return null;
  }

  static Future<String> supportDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('support_device_id');
    if (id == null || id.isEmpty) {
      id = 'D-${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString('support_device_id', id);
    }
    return id;
  }

  static Future<Map<String, dynamic>> supportTicket() async {
    final deviceId = await supportDeviceId();
    final existing = await client.from('support_tickets').select().eq('device_id', deviceId).maybeSingle();
    if (existing != null) return Map<String, dynamic>.from(existing);
    final row = {
      'id': 'T-${DateTime.now().millisecondsSinceEpoch}',
      'device_id': deviceId,
      'status': 'open',
    };
    await client.from('support_tickets').insert(row);
    return row;
  }

  static Future<List<Map<String, dynamic>>> supportMessages(String ticketId) async {
    final response = await client.from('support_messages').select().eq('ticket_id', ticketId).order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<void> supportSend({
    required String ticketId,
    required String sender,
    String? body,
    String? imageUrl,
  }) async {
    await client.from('support_messages').insert({
      'ticket_id': ticketId,
      'sender': sender,
      'body': body,
      'image_url': imageUrl,
    });
    await client.from('support_tickets').update({'updated_at': DateTime.now().toIso8601String()}).eq('id', ticketId);
  }

  static Future<String> uploadSupportImage(Uint8List bytes) async {
    final path = 'support/img_${DateTime.now().millisecondsSinceEpoch}.png';
    await client.storage.from('store-images').uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(contentType: 'image/png', upsert: true),
    );
    return client.storage.from('store-images').getPublicUrl(path);
  }
}

List<String> _mediaList(dynamic raw) {
  if (raw is List) {
    return raw.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList();
  }
  return const <String>[];
}
