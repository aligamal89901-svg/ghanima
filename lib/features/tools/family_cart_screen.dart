import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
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

  Future<void> _shareCode() async {
    await Share.share('انضم لسلة مشتريات البيت في غنيمة — أدخل الكود: ${_cart!['code']}');
  }

  Future<void> _approve() async {
    final cart = AiBridge.cart;
    for (final it in _items) {
      CartAdapter.add(cart, FeatureService.productFromRow(it), (it['qty'] as num?)?.toInt() ?? 1);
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
        title: 'سلة مشتركة',
        body: Padding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ToolsUi.card(child: Text('افتح سلة عائلية واحصل على كود مميز شاركه مع أهل البيت. هم يضيفون الأغراض من جوالاتهم، وأنت وحدك تراجع وتحذف وتعتمد الطلب.', style: ToolsUi.body)),
          const SizedBox(height: 16),
          ToolsUi.primaryButton(label: 'افتح سلة عائلية جديدة', icon: Icons.add_home_rounded, onTap: _create),
          const SizedBox(height: 20),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            style: ToolsUi.body,
            decoration: InputDecoration(
              hintText: 'أو أدخل كود سلة انضممت إليها',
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
    final participants = <String>{for (final it in _items) (it['added_by'] ?? '') as String}.where((x) => x.isNotEmpty).length;
    return ToolsUi.scaffold(
      title: _cart!['name'] as String? ?? 'سلة مشتركة',
      body: Column(children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            Text(_owner ? 'شارك هذا الكود مع أهل البيت' : 'أنت مشارك في هذه السلة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white70, fontSize: 11.5)),
            const SizedBox(height: 8),
            Text(_cart!['code'] as String, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 4)),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              GestureDetector(onTap: () { Clipboard.setData(ClipboardData(text: _cart!['code'] as String)); ToolsUi.toast(context, 'تم نسخ الكود'); }, child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.copy_rounded, size: 15, color: Colors.white), const SizedBox(width: 6), Text('نسخ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white))]))),
              const SizedBox(width: 10),
              GestureDetector(onTap: _shareCode, child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.share_rounded, size: 15, color: Colors.white), const SizedBox(width: 6), Text('مشاركة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white))]))),
            ]),
            const SizedBox(height: 10),
            Text('${_items.length} صنف • $participants مشارك • ${total.toStringAsFixed(0)} ر.ي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white70, fontSize: 12)),
          ]),
        ),
        if (!_owner)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppColors.secondary),
              const SizedBox(width: 8),
              Expanded(child: Text('وضعك: إضافة فقط — المالك وحده يراجع ويعتمد الطلب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textPrimary))),
            ]),
          ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: ToolsUi.searchField(controller: _search, hint: 'أضف غرضاً للسلة المشتركة...', onChanged: (v) => setState(() => _results = SupabaseService.cachedProducts.where((p) => p.name.contains(v)).take(12).toList()))),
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