import 'package:flutter/foundation.dart';
import '../../core/services/supabase_service.dart';
import 'data/models/driver_model.dart';

class DriversController extends ChangeNotifier {
  final List<Driver> _items = [];
  bool _loaded = false;

  DriversController() {
    load();
  }

  List<Driver> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    try {
      final rows = await SupabaseService.fetchDrivers();
      _items.clear();
      _items.addAll(rows.map((r) => Driver.fromJson(r)));
      _loaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Load drivers error: $e');
    }
  }

  Future<void> refresh() async {
    try {
      final rows = await SupabaseService.fetchDrivers();
      _items.clear();
      _items.addAll(rows.map((r) => Driver.fromJson(r)));
      _loaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Refresh drivers error: $e');
    }
  }
}