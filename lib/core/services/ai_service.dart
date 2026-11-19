import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/home/data/models/product.dart';
import 'ai_bridge.dart';
import 'push_service.dart';

class AiReply {
  final String reply;
  final List<Map<String, dynamic>> directives;
  final String provider;
  AiReply(this.reply, this.directives, this.provider);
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

  static Product _productFromItem(Map<String, dynamic> it) {
    return Product(
      id: (it['product_id'] ?? '') as String,
      name: (it['name'] ?? '') as String,
      price: ((it['price'] ?? 0) as num).toDouble(),
      unit: (it['unit'] ?? '') as String,
      categoryId: '',
      description: '',
    );
  }

  static List<String> executeDirectives(List<Map<String, dynamic>> directives) {
    final notes = <String>[];
    for (final d in directives) {
      if (d['directive'] == 'add_to_cart') {
        final cart = AiBridge.cart;
        final items = List<Map<String, dynamic>>.from(d['items'] as List? ?? []);
        if (cart != null) {
          for (final it in items) {
            cart.addQuantity(_productFromItem(it), (it['quantity'] as num?)?.toInt() ?? 1);
            notes.add((it['name'] ?? 'صنف') as String);
          }
        }
      }
    }
    return notes;
  }

  static Future<AiReply> ask(String message, List<Map<String, String>> history) async {
    final deviceId = await PushService.deviceId();
    final res = await Supabase.instance.client.functions.invoke(
      'bright-responder',
      body: {'message': message, 'history': history, 'device_id': deviceId},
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