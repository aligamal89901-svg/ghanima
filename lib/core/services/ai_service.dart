import 'package:supabase_flutter/supabase_flutter.dart';
import 'ai_bridge.dart';
import 'push_service.dart';
import 'supabase_service.dart';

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
    if (cart == null) return [];
    return [
      for (final it in cart.items)
        {'id': it.product.id, 'name': it.product.name, 'price': it.product.price, 'qty': it.quantity, 'unit': it.product.unit},
    ];
  }

  static List<Map<String, dynamic>> _favSnapshot() {
    final fav = AiBridge.favorites;
    if (fav == null) return [];
    return [
      for (final p in fav.items) {'id': p.id, 'name': p.name, 'price': p.price, 'unit': p.unit},
    ];
  }

  static AiExecution executeDirectives(List<Map<String, dynamic>> directives) {
    final added = <String>[];
    final missing = <String>[];
    for (final d in directives) {
      if (d['directive'] == 'add_to_cart') {
        final cart = AiBridge.cart;
        final items = List<Map<String, dynamic>>.from(d['items'] as List? ?? []);
        for (final it in items) {
          final id = (it['product_id'] ?? '') as String;
          final hit = SupabaseService.cachedProducts.where((p) => p.id == id).toList();
          final qty = (it['quantity'] as num?)?.toInt() ?? 1;
          if (hit.isEmpty) {
            missing.add((it['name'] ?? id) as String);
            continue;
          }
          if (cart != null) {
            cart.addQuantity(hit.first, qty);
            added.add('${hit.first.name} ×$qty');
          }
        }
      }
    }
    return AiExecution(added, missing);
  }

  static Future<AiReply> ask(String message, List<Map<String, String>> history) async {
    final deviceId = await PushService.deviceId();
    final res = await Supabase.instance.client.functions.invoke(
      'bright-responder',
      body: {
        'message': message,
        'history': history,
        'device_id': deviceId,
        'cart': _cartSnapshot(),
        'favorites': _favSnapshot(),
      },
    );
    final data = res.data;
    if (data is Map && data['error'] != null) throw Exception(data['error']);
    final m = Map<String, dynamic>.from(data as Map);
    return AiReply(
      _clean((m['reply'] as String?) ?? ''),
      List<Map<String, dynamic>>.from((m['directives'] as List?) ?? []),
      (m['provider'] as String?) ?? '',
    );
  }
}