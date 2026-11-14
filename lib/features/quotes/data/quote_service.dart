import '../../../core/services/supabase_service.dart';
import 'models/quote_model.dart';

class QuoteService {
  static Future<List<QuoteModel>> fetchQuotes() async {
    final response = await SupabaseService.client
        .from('quotes')
        .select()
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
    await SupabaseService.client.from('quotes').insert(quote.toRow());
  }

  static Future<void> updateQuote(QuoteModel quote) async {
    await SupabaseService.client
        .from('quotes')
        .update(quote.toRow())
        .eq('id', quote.id);
  }

  static Future<void> deleteQuote(String id) async {
    await SupabaseService.client.from('quotes').delete().eq('id', id);
  }
}