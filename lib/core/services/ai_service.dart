import 'package:supabase_flutter/supabase_flutter.dart';
import 'push_service.dart';

class AiReply {
  final String reply;
  final List<Map<String, dynamic>> directives;
  final String provider;
  AiReply(this.reply, this.directives, this.provider);
}

class AiService {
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
      (m['reply'] as String?) ?? '',
      List<Map<String, dynamic>>.from((m['directives'] as List?) ?? []),
      (m['provider'] as String?) ?? '',
    );
  }
}