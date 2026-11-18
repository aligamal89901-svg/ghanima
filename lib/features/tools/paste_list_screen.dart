import 'package:flutter/material.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/cart_adapter.dart';
import '../../core/services/feature_service.dart';

class PasteListScreen extends StatefulWidget {
  const PasteListScreen({super.key});
  @override
  State<PasteListScreen> createState() => _PasteListScreenState();
}

class _PasteListScreenState extends State<PasteListScreen> {
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>> _matched = [];
  List<String> _missing = [];
  bool _done = false;

  void _parse() {
    final lines = _ctrl.text.split(RegExp(r'[\n,،]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final matched = <Map<String, dynamic>>[];
    final missing = <String>[];
    for (final line in lines) {
      final hit = FeatureService.fuzzyFind(line);
      if (hit != null) {
        matched.add({...hit, 'qty': FeatureService.qtyFromLine(line), 'line': line});
      } else {
        missing.add(line);
      }
    }
    setState(() { _matched = matched; _missing = missing; _done = true; });
  }

  void _addAll() {
    final cart = AiBridge.cart;
    if (cart != null) {
      for (final m in _matched) {
        CartAdapter.add(cart, FeatureService.productFromRow(m), (m['qty'] as num).toInt());
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ أُضيف ${_matched.length} صنف للسلة')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('📝 لصق قائمة ذكي')),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(controller: _ctrl, maxLines: 6, decoration: const InputDecoration(hintText: 'الصق هنا من الواتساب...\nرز 5 كيلو\nحليب المراعي 2\nشيبس', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _parse, icon: const Icon(Icons.auto_awesome), label: const Text('حلّل القائمة')),
        const SizedBox(height: 16),
        if (_done) Expanded(child: ListView(children: [
          for (final m in _matched)
            Card(color: Colors.green.withOpacity(0.08), child: ListTile(dense: true, leading: const Icon(Icons.check_circle_rounded, color: Colors.green), title: Text(m['name'] as String), subtitle: Text('طابق: "${m['line']}" × ${m['qty']}'), trailing: Text('${m['price']} ر.ي'))),
          for (final m in _missing)
            Card(color: Colors.red.withOpacity(0.06), child: ListTile(dense: true, leading: const Icon(Icons.error_outline_rounded, color: Colors.redAccent), title: Text(m), subtitle: const Text('لم أجد هذا المنتج في المتجر'))),
        ])),
        if (_done && _matched.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: FilledButton.icon(onPressed: _addAll, icon: const Icon(Icons.add_shopping_cart_rounded), label: Text('أضف ${_matched.length} صنف للسلة'))),
        if (_done && _matched.isEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('لم أطابق أي صنف — جرّب أسماء أوضح', textAlign: TextAlign.center, style: TextStyle(color: t.hintColor))),
      ])),
    );
  }
}