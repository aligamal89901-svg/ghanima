import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/home/data/models/product.dart';
import 'push_service.dart';
import 'supabase_service.dart';

class FeatureService {
  static SupabaseClient get c => SupabaseService.client;
  static Future<String> me() => PushService.deviceId();

  static Future<List<Map<String, dynamic>>> myLists() async {
    final id = await me();
    final r = await c
        .from('shopping_lists')
        .select()
        .eq('device_id', id)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(r);
  }

  static Future<String> createList(String name, String emoji) async {
    final id = 'L-${DateTime.now().millisecondsSinceEpoch}';
    await c.from('shopping_lists').insert({
      'id': id,
      'device_id': await me(),
      'name': name,
      'emoji': emoji,
    });
    return id;
  }

  static Future<void> renameList(String id, String name, String emoji) => c
      .from('shopping_lists')
      .update({'name': name, 'emoji': emoji})
      .eq('id', id);

  static Future<void> deleteList(String id) =>
      c.from('shopping_lists').delete().eq('id', id);

  static Future<List<Map<String, dynamic>>> listItems(String listId) async {
    final r = await c
        .from('shopping_list_items')
        .select()
        .eq('list_id', listId);
    return List<Map<String, dynamic>>.from(r);
  }

  static Future<void> addListItem(String listId, Map<String, dynamic> row) =>
      c.from('shopping_list_items').insert({...row, 'list_id': listId});

  static Future<void> deleteListItem(String id) =>
      c.from('shopping_list_items').delete().eq('id', id);

  static Map<String, dynamic>? fuzzyFind(String line) {
    final q = line.trim().toLowerCase();
    if (q.isEmpty) return null;
    Map<String, dynamic>? best;
    int bestScore = 0;
    for (final prod in SupabaseService.cachedProducts) {
      final name = prod.name.toLowerCase();
      int score = 0;
      if (name == q) {
        score = 100;
      } else if (name.contains(q) || q.contains(name)) {
        score = 80;
      } else {
        final qw = q.split(RegExp(r'\s+')).where((w) => w.length > 2);
        for (final w in qw) {
          if (name.contains(w)) score += 30;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = {
          'id': prod.id,
          'name': prod.name,
          'price': prod.price,
          'unit': prod.unit,
          'product_id': prod.id,
          'image_url': prod.imageUrl,
          'imageUrl': prod.imageUrl,
        };
      }
    }
    return bestScore >= 30 ? best : null;
  }

  static int qtyFromLine(String line) {
    final m = RegExp(r'(\d+)').firstMatch(line);
    return m != null ? int.parse(m.group(1)!) : 1;
  }

  static Product productFromRow(Map<String, dynamic> it) {
    final hit = SupabaseService.cachedProducts
        .where((p) => p.id == it['product_id'])
        .toList();
    if (hit.isNotEmpty) return hit.first;
    return Product(
      id: (it['product_id'] ?? '') as String,
      name: (it['name'] ?? it['product_name'] ?? '') as String,
      price: ((it['price'] ?? it['product_price'] ?? 0) as num).toDouble(),
      unit: (it['unit'] ?? '') as String,
      categoryId: '',
      description: '',
      imageUrl:
          (it['image_url'] ?? it['imageUrl'] ?? it['image'] ?? '') as String,
    );
  }

  /// A shared-cart code stays usable for this long after the cart was made.
  /// Anything older is treated as dead and closed on the spot.
  static const Duration familyCodeTtl = Duration(hours: 24);

  static Future<Map<String, dynamic>> createFamily(String name) async {
    final owner = await me();
    // Starting a new cart retires the old one so its code stops working.
    try {
      await c
          .from('family_carts')
          .update({'status': 'closed'})
          .eq('owner_device', owner)
          .eq('status', 'open');
    } catch (_) {}
    final id = 'F-${DateTime.now().millisecondsSinceEpoch}';
    final code = (100000 + DateTime.now().millisecondsSinceEpoch % 900000)
        .toString();
    final row = {
      'id': id,
      'code': code,
      'owner_device': owner,
      'name': name,
    };
    await c.from('family_carts').insert(row);
    return row;
  }

  /// Joins only a real, still-live cart: the code must exist, the cart must be
  /// open, and it must have been created within [familyCodeTtl]. Stale carts are
  /// closed here so an old code can never be reused.
  static Future<Map<String, dynamic>?> joinFamily(String code) async {
    if (code.length < 6) return null;
    final r = await c
        .from('family_carts')
        .select()
        .eq('code', code)
        .eq('status', 'open')
        .maybeSingle();
    if (r == null) return null;
    final row = Map<String, dynamic>.from(r);
    final createdAt = DateTime.tryParse((row['created_at'] ?? '') as String);
    final owner = (row['owner_device'] ?? '') as String;
    final fresh = createdAt != null &&
        DateTime.now().toUtc().difference(createdAt.toUtc()) < familyCodeTtl;
    if (!fresh || owner.isEmpty) {
      try {
        await c
            .from('family_carts')
            .update({'status': 'closed'}).eq('id', row['id'] as String);
      } catch (_) {}
      return null;
    }
    return row;
  }

  static Future<void> familyAdd(
    String cartId,
    Map<String, dynamic> row,
    String by,
  ) => c.from('family_cart_items').insert({
    ...row,
    'cart_id': cartId,
    'added_by': by,
  });

  static Future<void> familyRemove(String itemId) =>
      c.from('family_cart_items').delete().eq('id', itemId);

  static Stream<List<Map<String, dynamic>>> familyStream(String cartId) => c
      .from('family_cart_items')
      .stream(primaryKey: ['id'])
      .eq('cart_id', cartId);

  static Future<void> familyClose(String cartId) =>
      c.from('family_carts').update({'status': 'closed'}).eq('id', cartId);

  static Future<List<Map<String, dynamic>>> voiceDrivers() async {
    final r = await c
        .from('drivers')
        .select('id,name')
        .eq('voice_enabled', true)
        .order('created_at');
    return List<Map<String, dynamic>>.from(r);
  }

  // One shared recorder for start/stop/cancel. Creating a new
  // AudioRecorder() per call stopped a different instance, so the real
  // recording never finalised (no moov box) and uploads were unplayable.
  static final AudioRecorder _recorder = AudioRecorder();

  static Future<String> startVoice() async {
    if (!await _recorder.hasPermission())
      throw Exception('microphone permission denied');
    if (await _recorder.isRecording()) await _recorder.stop();
    var path = '';
    if (!kIsWeb) {
      final dir = await getTemporaryDirectory();
      path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    }
    await _recorder.start(
      RecordConfig(
        encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
        numChannels: 1,
      ),
      path: path,
    );
    return path;
  }

  static Future<void> stopVoiceOnly() async {
    if (await _recorder.isRecording()) await _recorder.stop();
  }

  static Future<void> stopAndUploadVoice(
    String path,
    int seconds, {
    String? driverId,
    String method = 'driver',
  }) async {
    String? recorded;
    if (await _recorder.isRecording()) recorded = await _recorder.stop();
    final source = (recorded != null && recorded.isNotEmpty) ? recorded : path;
    if (source.isEmpty) throw StateError('voice file not found');
    final file = XFile(source);
    final bytes = await file.readAsBytes();
    if (bytes.length < 1024) throw StateError('voice recording is empty');
    final mime = file.mimeType ?? '';
    final webm = kIsWeb || mime.contains('webm') || mime.contains('opus');
    if (!webm) {
      final head = String.fromCharCodes(bytes.take(8192));
      final tail = String.fromCharCodes(
        bytes.skip(bytes.length > 131072 ? bytes.length - 131072 : 0),
      );
      if (!head.contains('moov') && !tail.contains('moov')) {
        throw StateError('voice file is incomplete, please record again');
      }
    }
    final ext = webm ? 'webm' : 'm4a';
    final id = 'V-${DateTime.now().millisecondsSinceEpoch}';
    final storagePath = 'voice/$id.$ext';
    await c.storage
        .from('store-images')
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: webm ? 'audio/webm' : 'audio/mp4',
            upsert: true,
          ),
        );
    final url = c.storage.from('store-images').getPublicUrl(storagePath);
    await c.from('voice_orders').insert({
      'id': id,
      'device_id': await me(),
      'driver_id': driverId,
      'audio_url': '$url#delivery=$method',
      'duration_sec': seconds,
      'status': 'pending',
    });
  }

  static Future<void> cancelVoice(String path) async {
    try {
      if (await _recorder.isRecording()) await _recorder.cancel();
    } catch (_) {}
  }

  /// حساب العميل من دالة السيرفر: الجدول مقفول على المفتاح العام لاحقاً،
  /// والدالة تُرجع رصيد العميل نفسه فقط وبلا كود.
  static Future<Map<String, dynamic>?> myCredit() async {
    try {
      final res = await c.rpc(
        'ledger_my_account',
        params: {'p_device': await me()},
      );
      final m = res is Map
          ? Map<String, dynamic>.from(res)
          : <String, dynamic>{};
      if ('${m['status']}' != 'ok') return null;
      return <String, dynamic>{
        'enabled': m['enabled'],
        'monthly_limit': m['monthly_limit'],
        'balance': (m['balance'] as num?)?.toDouble() ?? 0,
      };
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> myLedger() async {
    try {
      final res = await c.rpc(
        'ledger_my_entries',
        params: {'p_device': await me()},
      );
      final m = res is Map
          ? Map<String, dynamic>.from(res)
          : <String, dynamic>{};
      if ('${m['status']}' != 'ok') return const <Map<String, dynamic>>[];
      return ((m['rows'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  static Future<List<Map<String, dynamic>>> myInvoices() async {
    final r = await c
        .from('invoices')
        .select()
        .eq('device_id', await me())
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(r);
  }

  static Future<Map<String, dynamic>?> openOrder() async {
    final r = await c
        .from('orders')
        .select()
        .eq('customer_device_id', await me())
        .inFilter('status', ['received', 'reviewing', 'preparing'])
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return r == null ? null : Map<String, dynamic>.from(r);
  }

  static Future<void> attachItem(
    String orderId,
    Map<String, dynamic> prod,
    int qty,
  ) async {
    await c.from('order_items').insert({
      'order_id': orderId,
      'product_id': prod['id'],
      'product_name': prod['name'],
      'product_price': prod['price'],
      'quantity': qty,
      'item_status': 'pending',
    });
    final o = await c.from('orders').select('total').eq('id', orderId).single();
    await c
        .from('orders')
        .update({
          'total': (o['total'] as num) + (prod['price'] as num) * qty,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', orderId);
  }

  static Future<void> requestFresh(
    String productId,
    String name, {
    String? driverId,
    String method = 'driver',
  }) async {
    final id = await me();
    await c.from('fresh_requests').insert({
      'device_id': id,
      'product_id': productId,
      'product_name': '[delivery:$method] $name',
      'driver_id': method == 'driver' ? driverId : null,
    });
  }

  static Future<List<Map<String, dynamic>>> myFresh() async {
    final r = await c
        .from('fresh_requests')
        .select()
        .eq('device_id', await me())
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(r);
  }

  static Future<List<Map<String, dynamic>>> lastOrders() async {
    final r = await c
        .from('orders')
        .select('id,total,created_at,status')
        .eq('customer_device_id', await me())
        .order('created_at', ascending: false)
        .limit(3);
    return List<Map<String, dynamic>>.from(r);
  }

  static Future<List<Map<String, dynamic>>> orderItems(String orderId) async {
    final r = await c.from('order_items').select().eq('order_id', orderId);
    return List<Map<String, dynamic>>.from(r);
  }
}
