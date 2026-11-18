import '../../../core/services/push_service.dart';
import '../../../core/services/supabase_service.dart';
import 'models/quote_model.dart';

class QuoteService {
  static Future<List<QuoteModel>> fetchQuotes() async {
    final deviceId = await PushService.deviceId();
    final response = await SupabaseService.client
        .from('quotes')
        .select()
        .eq('device_id', deviceId)
        .order('number', ascending: false);
    final rows = List<Map<String, dynamic>>.from(response);
    return [for (final r in rows) QuoteModel.fromRow(r)];
  }

  static Future<int> nextNumber() async {
    final response = await SupabaseService.client
        .from('quotes')
        .select('number')
        .order('number', ascending: false)
        .limit(1);
    final rows = List<Map<String, dynamic>>.from(response);
    if (rows.isEmpty) return 1001;
    return (rows.first['number'] as num).toInt() + 1;
  }

  static Future<void> insertQuote(QuoteModel quote) async {
    final deviceId = await PushService.deviceId();
    final row = Map<String, dynamic>.from(quote.toRow());
    row['device_id'] = deviceId;
    await SupabaseService.client.from('quotes').insert(row);
  }

  static Future<void> updateQuote(QuoteModel quote) async {
    final deviceId = await PushService.deviceId();
    await SupabaseService.client
        .from('quotes')
        .update(quote.toRow())
        .eq('id', quote.id)
        .eq('device_id', deviceId);
  }

  static Future<void> deleteQuote(String id) async {
    final deviceId = await PushService.deviceId();
    await SupabaseService.client
        .from('quotes')
        .delete()
        .eq('id', id)
        .eq('device_id', deviceId);
  }
}