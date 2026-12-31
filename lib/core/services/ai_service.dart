import 'package:supabase_flutter/supabase_flutter.dart';
import 'ai_bridge.dart';
import 'push_service.dart';
import 'supabase_service.dart';import '../branch_service.dart';
import '../../core/utils/format.dart';

class AiReply {
  final String reply;
  final List<Map<String, dynamic>> directives;
  final String provider;
  AiReply(this.reply, this.directives, this.provider);
}

class AiExecution {
  final List<String> added;
  final List<String> missing;
  AiExecution(this.added, this.missing);
}

class AiService {
  static String _clean(String raw) {
    return raw
        .replaceAll(RegExp(r'\*\*?'), '')
        .replaceAll(RegExp(r'#{1,3}\s?'), '')
        .replaceAll('`', '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static List<Map<String, dynamic>> _cartSnapshot() {
    final cart = AiBridge.cart;
    return [
      for (final it in cart.items)
        {'id': it.product.id, 'name': cleanProductName(it.product.name), 'price': it.product.price, 'qty': it.quantity, 'unit': it.product.unit}
    ];
  }

  static List<Map<String, dynamic>> _favSnapshot() {
    final fav = AiBridge.favorites;
    return [
      for (final p in fav.items) {'id': p.id, 'name': p.name, 'price': p.price, 'unit': p.unit},
    ];
  }

  static AiExecution executeDirectives(List<Map<String, dynamic>> directives) {
    final added = <String>[];
    final missing = <String>[];
    final cart = AiBridge.cart;
    for (final d in directives) {
      if (d['directive'] == 'add_to_cart') {
        final items = List<Map<String, dynamic>>.from(d['items'] as List? ?? []);
        for (final it in items) {
          final id = (it['product_id'] ?? '') as String;
          final hit = SupabaseService.cachedProducts.where((p) => p.id == id).toList();
          final qty = (it['quantity'] as num?)?.toInt() ?? 1;
          if (hit.isEmpty) {
            missing.add((it['name'] ?? id) as String);
            continue;
          }
          cart.addQuantity(hit.first, qty);
          added.add('${hit.first.name} ×$qty');
        }
      }
    }
    return AiExecution(added, missing);
  }

  // بطاقات المنتجات القادمة من الخادم لا تحمل صورة المنتج؛ نكملها هنا
  // من بيانات المنتج الحقيقية (image_url) حتى تصل الصورة إلى بطاقة
  // المحادثة حتى لو لم تكن قائمة المنتجات محملة بعد في الذاكرة.
  static Future<void> _enrichCards(List<Map<String, dynamic>> directives) async {
    final cards = <Map<String, dynamic>>[];
    for (final d in directives) {
      if (d['directive'] == 'product_cards') {
        cards.addAll(List<Map<String, dynamic>>.from(d['items'] as List? ?? []));
      }
    }
    if (cards.isEmpty) return;
    String idOf(Map<String, dynamic> it) => (it['id'] ?? it['product_id'] ?? '').toString();
    final unknown = cards.any((it) => !SupabaseService.cachedProducts.any((p) => p.id == idOf(it)));
    if (unknown) {
      try {
        SupabaseService.cachedProducts = await SupabaseService.fetchProducts();
      } catch (_) {}
    }
    for (final it in cards) {
      for (final p in SupabaseService.cachedProducts) {
        if (p.id == idOf(it)) {
          it['image_url'] = p.imageUrl;
          it['name'] = p.name;
          it['price'] = p.price;
          it['unit'] = p.unit;
          break;
        }
      }
    }
  }

  static Future<AiReply> ask(String message, List<Map<String, String>> history) async {
    final deviceId = await PushService.deviceId();
    final res = await Supabase.instance.client.functions.invoke(
      'bright-responder',
      body: {
        'message': message,
        'history': history,
        'device_id': deviceId,            'branch_id': BranchService.selectedId,
        'cart': _cartSnapshot(),
        'favorites': _favSnapshot(),
      },
    );
    final data = res.data;
    if (data is Map && data['error'] != null) throw Exception(data['error']);
    final m = Map<String, dynamic>.from(data as Map);
    final directives = List<Map<String, dynamic>>.from((m['directives'] as List?) ?? []);
    await _enrichCards(directives);
    return AiReply(
      _clean((m['reply'] as String?) ?? ''),
      directives,
      (m['provider'] as String?) ?? '',
    );
  }
}
