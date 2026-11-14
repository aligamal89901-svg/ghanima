import 'package:flutter/foundation.dart';
import 'data/models/quote_model.dart';
import 'data/quote_service.dart';

class QuotesController extends ChangeNotifier {
  final List<QuoteModel> _items = [];
  bool _loading = true;
  bool _busy = false;

  List<QuoteModel> get items => List.unmodifiable(_items);
  bool get loading => _loading;
  bool get busy => _busy;

  Future<void> load() async {
    await _rebuild();
    _loading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    if (_busy) return;
    _busy = true;
    try {
      await _rebuild();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _rebuild() async {
    try {
      final fresh = await QuoteService.fetchQuotes();
      _items
        ..clear()
        ..addAll(fresh);
    } catch (e) {
      debugPrint('Quotes load error: $e');
    }
  }

  Future<QuoteModel?> create({
    required List<QuoteItem> items,
    required int validDays,
    double discountPercent = 0,
    String? note,
  }) async {
    if (items.isEmpty) return null;
    _busy = true;
    notifyListeners();
    try {
      final number = await QuoteService.nextNumber();
      final now = DateTime.now();
      final quote = QuoteModel(
        id: '${now.millisecondsSinceEpoch}-$number',
        number: number,
        createdAt: now,
        validUntil: now.add(Duration(days: validDays)),
        items: items,
        discountPercent: discountPercent,
        note: note,
      );
      await QuoteService.insertQuote(quote);
      _items.insert(0, quote);
      return quote;
    } catch (e) {
      debugPrint('Quote create error: $e');
      return null;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> remove(String id) async {
    try {
      await QuoteService.deleteQuote(id);
      _items.removeWhere((q) => q.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Quote delete error: $e');
    }
  }
}