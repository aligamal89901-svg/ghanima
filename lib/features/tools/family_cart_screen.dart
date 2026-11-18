import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/cart_adapter.dart';
import '../../core/services/feature_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_theme.dart';
import '../home/data/models/product.dart';
import 'tools_theme.dart';

class FamilyCartScreen extends StatefulWidget {
  const FamilyCartScreen({super.key});
  @override
  State<FamilyCartScreen> createState() => _FamilyCartScreenState();
}

class _FamilyCartScreenState extends State<FamilyCartScreen> {
  Map<String, dynamic>? _cart;
  List<Map<String, dynamic>> _items = [];
  bool _owner = false;
  final _code = TextEditingController();
  final _search = TextEditingController();
  List<Product> _results = [];

  @override
  void initState() { super.initState(); _results = SupabaseService.cachedProducts.take(12).toList(); }

  Future<void> _create() async {
    final c = await FeatureService.createFamily('سلة البيت');
    if (!mounted) return;
    setState(() { _cart = c; _owner = true; });
    _watch();
  }

  Future<void> _join() async {
    final c = await FeatureService.joinFamily(_code.text.trim());
    if (c == null) {
      if (mounted) ToolsUi.toast(context, 'كود غير صحيح أو سلة مغلقة');
      return;
    }
    final me = await FeatureService.me();
    if (!mounted) return;
    setState(() { _cart = c; _owner = c['owner_device'] == me; });
    _watch();
  }

  void _watch() {
    FeatureService.familyStream(_cart!['id'] as String).listen((rows) {
      if (mounted) setState(() => _items = rows);
    });
  }

  Future<void> _add(Product p) async {
    final me = await FeatureService.me();
    await FeatureService.familyAdd(_cart!['id'] as String, {'product_id': p.id, 'name': p.name, 'price': p.price, 'unit': p.unit, 'qty': 1}, me);
  }

  Future<void> _approve() async {
    final cart = AiBridge.cart;
    if (cart != null) {
      for (final it in _items) {
        CartAdapter.add(cart, FeatureService.productFromRow(it), (it['qty'] as num?)?.toInt() ?? 1);
      }
    }
    await FeatureService.familyClose(_cart!['id'] as String);
    if (mounted) {
      ToolsUi.toast(context, 'اعتُمدت سلة البيت ونزلت في سلتك');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cart == null) {
      return ToolsUi.scaffold(
        title: 'سلة البيت المشتركة',
        body: Padding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ToolsUi.card(child: Text('افتح سلة عائلية وشارك الكود مع أهل البيت — يضيفون الأغراض من جوالاتهم وتظهر لك لحظياً لتراجع وتعتمد.', style: ToolsUi.body)),
          const SizedBox(height: 16),
          ToolsUi.primaryButton(label: 'افتح سلة عائلية جديدة', icon: Icons.add_home_rounded, onTap: _create),
          const SizedBox(height: 20),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            style: ToolsUi.body,
            decoration: InputDecoration(
              hintText: 'أو أدخل كود سلة موجودة',
              hintStyle: ToolsUi.sub,
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.divider)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary)),
            ),
          ),
          const SizedBox(height: 10),
          ToolsUi.ghostButton(label: 'انضم للسلة', onTap: _join),
        ])),
      );
    }
    final total = _items.fold<double>(0, (s, i) => s + ((i['price'] as num?)?.toDouble() ?? 0) * ((i['qty'] as num?)?.toInt() ?? 1));
    return ToolsUi.scaffold(
      title: _cart!['name'] as String? ?? 'سلة البيت',
      actions: [IconButton(tooltip: 'نسخ الكود', icon: Icon(Icons.copy_rounded, color: AppColors.primary), onPressed: () {
        Clipboard.setData(ClipboardData(text: _cart!['code'] as String));
        ToolsUi.toast(context, 'الكود: ${_cart!['code']} — انسخه وشاركه');
      })],
      body: Column(children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(16)),
          child: Text('كود المشاركة: ${_cart!['code']}  •  ${_items.length} صنف  •  ${total.toStringAsFixed(0)} ر.ي', textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w800, color: Colors.white)),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: ToolsUi.searchField(controller: _search, hint: 'أضف غرضاً للسلة العائلية...', onChanged: (v) => setState(() => _results = SupabaseService.cachedProducts.where((p) => p.name.contains(v)).take(12).toList()))),
        SizedBox(height: 120, child: ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), itemCount: _results.length, itemBuilder: (c, i) {
          final p = _results[i];
          return Container(width: 120, margin: const EdgeInsets.only(left: 8), child: ToolsUi.card(onTap: () => _add(p), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            const Spacer(),
            Text('${p.price} ر.ي', style: ToolsUi.price),
          ])));
        })),
        Expanded(child: ListView.builder(itemCount: _items.length, itemBuilder: (c, i) {
          final it = _items[i];
          return ListTile(dense: true, title: Text(it['name'] as String, style: ToolsUi.body), subtitle: Text('${it['price']} ر.ي × ${it['qty']}', style: ToolsUi.sub), trailing: _owner ? IconButton(icon: Icon(Icons.delete_outline_rounded, color: AppColors.textSecondary), onPressed: () => FeatureService.familyRemove(it['id'] as String)) : null);
        })),
        if (_owner) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), child: ToolsUi.primaryButton(label: 'اعتمد السلة وأنزلها في سلتك', icon: Icons.verified_rounded, onTap: _items.isEmpty ? null : _approve)),
      ]),
    );
  }
}