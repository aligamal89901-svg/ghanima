import 'package:flutter/material.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/cart_adapter.dart';
import '../../core/services/feature_service.dart';
import '../../core/theme/app_theme.dart';
import 'tools_theme.dart';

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
    ToolsUi.toast(context, 'أُضيف ${_matched.length} صنف للسلة');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return ToolsUi.scaffold(
      title: '📝 لصق قائمة ذكي',
      body: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: _ctrl,
          maxLines: 6,
          style: ToolsUi.body,
          decoration: InputDecoration(
            hintText: 'الصق هنا من الواتساب...\nرز 5 كيلو\nحليب المراعي 2\nشيبس',
            hintStyle: ToolsUi.sub,
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppColors.divider)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppColors.primary)),
          ),
        ),
        const SizedBox(height: 12),
        ToolsUi.primaryButton(label: 'حلّل القائمة', icon: Icons.auto_awesome, onTap: _parse),
        const SizedBox(height: 16),
        if (_done) Expanded(child: ListView(children: [
          for (final m in _matched)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: ToolsUi.card(tint: AppColors.primary.withValues(alpha: 0.05), child: Row(children: [
              Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m['name'] as String, style: ToolsUi.body),
                Text('طابق: "${m['line']}" × ${m['qty']}', style: ToolsUi.sub),
              ])),
              Text('${m['price']} ر.ي', style: ToolsUi.price),
            ]))),
          for (final m in _missing)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: ToolsUi.card(tint: AppColors.secondary.withValues(alpha: 0.06), child: Row(children: [
              Icon(Icons.error_outline_rounded, color: AppColors.secondary, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m, style: ToolsUi.body),
                Text('لم أجد هذا المنتج في المتجر', style: ToolsUi.sub),
              ])),
            ]))),
        ])),
        if (_done && _matched.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: ToolsUi.primaryButton(label: 'أضف ${_matched.length} صنف للسلة', icon: Icons.add_shopping_cart_rounded, onTap: _addAll)),
        if (_done && _matched.isEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('لم أطابق أي صنف — جرّب أسماء أوضح', textAlign: TextAlign.center, style: ToolsUi.sub)),
      ])),
    );
  }
}