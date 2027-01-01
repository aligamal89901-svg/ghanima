import 'package:supabase_flutter/supabase_flutter.dart';

import 'ai_bridge.dart';
import 'ai_intent.dart';
import 'push_service.dart';
import 'supabase_service.dart';
import '../branch_service.dart';
import '../../features/home/data/models/product.dart';

class AiReply {
  final String reply;
  final List<Map<String, dynamic>> directives;
  final String provider;
  AiReply(this.reply, this.directives, this.provider);
}

class AiExecution {
  final List<String> added;
  final List<String> missing;
  final double total;
  AiExecution(this.added, this.missing, [this.total = 0]);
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

  static String money(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  static List<Map<String, dynamic>> _cartSnapshot() {
    final cart = AiBridge.cart;
    return [
      for (final it in cart.items)
        {
          'id': it.product.id,
          'name': it.product.name,
          'price': it.product.price,
          'qty': it.quantity,
          'unit': it.product.unit,
        },
    ];
  }

  static List<Map<String, dynamic>> _favSnapshot() {
    final fav = AiBridge.favorites;
    return [
      for (final p in fav.items)
        {'id': p.id, 'name': p.name, 'price': p.price, 'unit': p.unit},
    ];
  }

  /// أفضل المنتجات المحمّلة مطابقةً لرسالة العميل.
  static List<Product> _matchLoaded(String message, {int limit = 1}) {
    final kws = AiIntent.keywords(message);
    if (kws.isEmpty) return const [];
    final scored =
        SupabaseService.cachedProducts
            .map((p) => MapEntry(p, AiIntent.scoreName(p.name, kws)))
            .where((e) => e.value > 0)
            .toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in scored.take(limit)) e.key];
  }

  /// الخادم أحياناً يفهم «حطهن بالسلة» كطلب عرض فقط ويرد بالبطاقات دون تنفيذ.
  /// هنا نحوّل النية إلى أمر إضافة فعلي مبني على البطاقات المعروضة (أو على
  /// المنتجات المحمّلة إذا لم تأتِ بطاقات)، فتصير الإضافة حقيقية لا كلاماً.
  static void _autoAdd(String message, List<Map<String, dynamic>> directives) {
    final already = directives.any(
      (d) =>
          d['directive'] == 'add_to_cart' &&
          (d['items'] as List?)?.isNotEmpty == true,
    );
    if (already) return;
    if (!AiIntent.wantsAddToCart(message)) return;

    final cards = <Map<String, dynamic>>[];
    for (final d in directives) {
      if (d['directive'] == 'product_cards') {
        cards.addAll(
          List<Map<String, dynamic>>.from(d['items'] as List? ?? []),
        );
      }
    }

    final picked = <Map<String, dynamic>>[];
    if (cards.isNotEmpty) {
      final idx = AiIntent.pickIndices([
        for (final c in cards) (c['name'] ?? '').toString(),
      ], message);
      for (final i in idx) {
        picked.add(cards[i]);
      }
    } else {
      final plural = AiIntent.isPluralRef(message);
      for (final p in _matchLoaded(message, limit: plural ? 2 : 1)) {
        picked.add({
          'id': p.id,
          'name': p.name,
          'price': p.price,
          'unit': p.unit,
        });
      }
    }
    if (picked.isEmpty) return;

    directives.add({
      'directive': 'add_to_cart',
      'items': [
        for (final c in picked)
          {
            'product_id': (c['id'] ?? c['product_id'] ?? '').toString(),
            'name': (c['name'] ?? '').toString(),
            'quantity': 1,
          },
      ],
      'auto': true,
    });
  }

  static AiExecution executeDirectives(List<Map<String, dynamic>> directives) {
    final added = <String>[];
    final missing = <String>[];
    var total = 0.0;
    final cart = AiBridge.cart;
    for (final d in directives) {
      if (d['directive'] != 'add_to_cart') continue;
      final items = List<Map<String, dynamic>>.from(d['items'] as List? ?? []);
      for (final it in items) {
        final id = (it['product_id'] ?? it['id'] ?? '').toString();
        final wanted = (it['name'] ?? '').toString();
        final qty = (it['quantity'] as num?)?.toInt() ?? 1;
        var hit = SupabaseService.cachedProducts
            .where((p) => p.id == id)
            .toList();
        // بعض الردود ترسل الاسم فقط أو معرّفاً برقم — نطابق بالاسم عندها.
        if (hit.isEmpty && wanted.isNotEmpty) {
          final byName = _matchLoaded(wanted);
          if (byName.isNotEmpty) hit = [byName.first];
        }
        if (hit.isEmpty) {
          missing.add(wanted.isEmpty ? id : wanted);
          continue;
        }
        final p = hit.first;
        if (p.isOutOfStock) {
          missing.add('${p.name} (غير متوفر)');
          continue;
        }
        cart.addQuantity(p, qty);
        final line = p.price * qty;
        total += line;
        added.add('${p.name} ×$qty — ${money(line)} ريال');
      }
    }
    return AiExecution(added, missing, total);
  }

  // بطاقات المنتجات القادمة من الخادم لا تحمل صورة المنتج؛ نكملها هنا
  // من بيانات المنتج الحقيقية (image_url) حتى تصل الصورة إلى بطاقة
  // المحادثة حتى لو لم تكن قائمة المنتجات محملة بعد في الذاكرة.
  static Future<void> _enrichCards(
    List<Map<String, dynamic>> directives,
  ) async {
    final cards = <Map<String, dynamic>>[];
    for (final d in directives) {
      if (d['directive'] == 'product_cards') {
        cards.addAll(
          List<Map<String, dynamic>>.from(d['items'] as List? ?? []),
        );
      }
    }
    if (cards.isEmpty) return;
    String idOf(Map<String, dynamic> it) =>
        (it['id'] ?? it['product_id'] ?? '').toString();
    final unknown = cards.any(
      (it) => !SupabaseService.cachedProducts.any((p) => p.id == idOf(it)),
    );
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

  static Future<AiReply> ask(
    String message,
    List<Map<String, String>> history,
  ) async {
    final deviceId = await PushService.deviceId();
    final res = await Supabase.instance.client.functions.invoke(
      'bright-responder',
      body: {
        'message': message,
        'history': history,
        'device_id': deviceId,
        'branch_id': BranchService.selectedId,
        'cart': _cartSnapshot(),
        'favorites': _favSnapshot(),
      },
    );
    final data = res.data;
    if (data is Map && data['error'] != null) throw Exception(data['error']);
    final m = Map<String, dynamic>.from(data as Map);
    final directives = List<Map<String, dynamic>>.from(
      (m['directives'] as List?) ?? [],
    );
    await _enrichCards(directives);
    // نية «أضف للسلة» تُنفَّذ هنا حتى لو ردّ الخادم بالبطاقات وحدها.
    _autoAdd(message, directives);
    return AiReply(
      _clean((m['reply'] as String?) ?? ''),
      directives,
      (m['provider'] as String?) ?? '',
    );
  }
}
