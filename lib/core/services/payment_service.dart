import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../branch_service.dart';
class PaymentService {
  static SupabaseClient get _c => Supabase.instance.client;
  static Future<List<Map<String,dynamic>>> fetchMethods() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final rows = await _c.from('payment_methods').select().eq('is_active', true).order('created_at');
      final list = List<Map<String,dynamic>>.from(rows as List).where((m) => m['branch_id'] == null || m['branch_id'] == BranchService.selectedId).toList();
      await prefs.setString('cache_payment_methods', jsonEncode(list));
      return list;
    } catch (_) {
      final raw = prefs.getString('cache_payment_methods');
      if (raw == null) return [];
      return List<Map<String,dynamic>>.from(jsonDecode(raw) as List);
    }
  }
  static Future<double> fetchRate() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final row = await _c.from('app_settings').select('sar_rate').eq('id', 1).maybeSingle();
      final rate = double.tryParse('${row?['sar_rate']}') ?? 415;
      await prefs.setDouble('cache_sar_rate', rate);
      return rate;
    } catch (_) { return prefs.getDouble('cache_sar_rate') ?? 415; }
  }
  static Future<String?> uploadReceipt(Uint8List bytes, String name) async {
    final path = 'receipts/${DateTime.now().millisecondsSinceEpoch}_$name';
    await _c.storage.from('receipts').uploadBinary(path, bytes);
    return _c.storage.from('receipts').getPublicUrl(path);
  }
}
