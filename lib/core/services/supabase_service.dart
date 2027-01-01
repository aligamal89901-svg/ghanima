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
  static bool homeLoaded = false; static int? _productsCacheBranch; static DateTime? _productsCacheAt; static bool _productsRefreshing = false;

  static Future<void> initialize() async {
    await Supabase.initialize(url: _url, publishableKey: _anonKey);
    client = Supabase.instance.client;
  }

  static Future<void> prefetchHomeData() async {
    try { cachedProducts = await fetchProducts(); } catch (e) { debugPrint('Prefetch products error: $e'); }
    try { cachedOffers = await fetchOffers(); } catch (e) { debugPrint('Prefetch offers error: $e'); }
    homeLoaded = true;
  }

  static Product _productFromRow(Map<String, dynamic> r) => Product(id: r['id'] as String, name: r['name'] as String, price: double.parse(r['price'].toString()), unit: (r['unit'] as String?) ?? '', categoryId: (r['category_id'] as String?) ?? '', description: (r['description'] as String?) ?? '', imageUrl: r['image_url'] as String?, isOutOfStock: r['is_out_of_stock'] == true);
  static Future<List<Product>> fetchProducts({bool forceRefresh = false}) async {
    final branch = BranchService.selectedId;
    bool fresh(DateTime? t) => t != null && DateTime.now().difference(t) < const Duration(hours: 1);
    if (!forceRefresh && cachedProducts.isNotEmpty && _productsCacheBranch == branch && fresh(_productsCacheAt)) return cachedProducts;
    if (!forceRefresh && cachedProducts.isEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final at = prefs.getInt('products_cache_at_$branch');
        final raw = prefs.getString('products_cache_v2_$branch');
        if (at != null && raw != null && fresh(DateTime.fromMillisecondsSinceEpoch(at))) {
          final rows = List<Map<String, dynamic>>.from((jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e as Map)));
          cachedProducts = rows.map(_productFromRow).toList();
          _productsCacheBranch = branch; _productsCacheAt = DateTime.fromMillisecondsSinceEpoch(at);
          return cachedProducts;
        }
      } catch (e) { debugPrint('Products cache read error: $e'); }
    }
    final rowsAll = <Map<String, dynamic>>[];
    for (var from = 0; ; from += 1000) {
      final page = await client.from('products').select('id,name,price,unit,category_id,description,image_url,is_out_of_stock,branch_id').or('branch_id.eq.$branch,branch_id.eq.0').not('image_url', 'is', null).neq('image_url', '').eq('is_hidden', false).order('created_at', ascending: false).range(from, from + 999);
      final rows = List<Map<String, dynamic>>.from(page);
      rowsAll.addAll(rows);
      if (rows.length < 1000) break;
    }
    cachedProducts = rowsAll.map(_productFromRow).toList();
    _productsCacheBranch = branch; _productsCacheAt = DateTime.now();
    try { final prefs = await SharedPreferences.getInstance(); await prefs.setString('products_cache_v2_$branch', jsonEncode(rowsAll)); await prefs.setInt('products_cache_at_$branch', _productsCacheAt!.millisecondsSinceEpoch); } catch (_) {}
    return cachedProducts;
  }
  static Future<List<Offer>> fetchOffers() async {
    final response = await client.from('offers').select('id,title,subtitle,badge,discount_percent,category_id,color_start,color_end,end_at,card_type,branch_id,image_url').eq('branch_id', BranchService.selectedId).order('created_at', ascending: false);
    final rows = List<Map<String, dynamic>>.from(response);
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
