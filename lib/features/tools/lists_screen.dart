import 'package:flutter/material.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/cart_adapter.dart';
import '../../core/services/feature_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_theme.dart';
import '../home/data/models/product.dart';
import 'tools_theme.dart';

class ListsScreen extends StatefulWidget {
  const ListsScreen({super.key});
  @override
  State<ListsScreen> createState() => _ListsScreenState();
}

class _ListsScreenState extends State<ListsScreen> {
  List<Map<String, dynamic>> _lists = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final l = await FeatureService.myLists();
      if (mounted) setState(() { _lists = l; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final name = TextEditingController();
    IconData picked = Icons.shopping_cart;
    const options = <IconData>[Icons.shopping_cart, Icons.celebration, Icons.eco, Icons.bakery_dining, Icons.local_pizza];
    final ok = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (c, setS) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('قائمة جديدة', style: ToolsUi.title),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, style: ToolsUi.body, decoration: InputDecoration(hintText: 'مثال: مقاضي الأسبوع (اختياري)', hintStyle: ToolsUi.sub, filled: true, fillColor: AppColors.background, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.divider)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.primary)))),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final ic in options)
            GestureDetector(
              onTap: () => setS(() => picked = ic),
              child: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  gradient: picked == ic ? LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]) : null,
                  color: picked == ic ? null : AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: picked == ic ? Colors.transparent : AppColors.divider),
                ),
                child: Icon(ic, size: 20, color: picked == ic ? Colors.white : AppColors.textSecondary),
              ),
            ),
        ]),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text('إلغاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text('إنشاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary))),
      ],
    )));
    if (ok != true) return;
    final finalName = name.text.trim().isEmpty ? 'قائمة جديدة' : name.text.trim();
    await FeatureService.createList(finalName, 'cart');
    if (mounted) ToolsUi.toast(context, 'أُنشئت "$finalName" — افتحها وأضف منتجاتها');
    _load();
  }

  Future<void> _addAll(Map<String, dynamic> list) async {
    final items = await FeatureService.listItems(list['id'] as String);
    for (final it in items) {
      CartAdapter.add(AiBridge.cart, FeatureService.productFromRow(it), (it['qty'] as num?)?.toInt() ?? 1);
    }
    if (mounted) ToolsUi.toast(context, 'أُضيفت قائمة "${list['name']}" كاملة للسلة');
  }

  @override
  Widget build(BuildContext context) {
    return ToolsUi.scaffold(
      title: 'قوائمي الجاهزة',
      floating: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        onPressed: _create,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('قائمة جديدة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _lists.isEmpty
              ? ToolsUi.empty(Icons.shopping_cart_outlined, 'لا قوائم بعد', 'أنشئ "مقاضي الأسبوع" وأضفها للسلة بضغطة واحدة')
              : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), itemCount: _lists.length, itemBuilder: (c, i) {
                  final l = _lists[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ToolsUi.card(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListDetailScreen(list: l))),
                      child: Row(children: [
                        ToolsUi.iconTile(Icons.list_alt),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l['name'] as String, style: ToolsUi.title),
                          const SizedBox(height: 3),
                          Text('اضغط للفتح والتخصيص', style: ToolsUi.sub),
                        ])),
                        IconButton(tooltip: 'أضف الكل للسلة', icon: Icon(Icons.add_shopping_cart_rounded, color: AppColors.primary), onPressed: () => _addAll(l)),
                        IconButton(icon: Icon(Icons.delete_outline_rounded, color: AppColors.textSecondary), onPressed: () async { await FeatureService.deleteList(l['id'] as String); _load(); }),
                      ]),
                    ),
                  );
                }),
    );
  }
}

class ListDetailScreen extends StatefulWidget {
  final Map<String, dynamic> list;
  const ListDetailScreen({super.key, required this.list});
  @override
  State<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends State<ListDetailScreen> {
  List<Map<String, dynamic>> _items = [];
  final _search = TextEditingController();
  List<Product> _results = [];

  @override
  void initState() { super.initState(); _load(); _results = SupabaseService.cachedProducts.take(15).toList(); }

  Future<void> _load() async {
    final i = await FeatureService.listItems(widget.list['id'] as String);
    if (mounted) setState(() => _items = i);
  }

  @override
  Widget build(BuildContext context) {
    return ToolsUi.scaffold(
      title: widget.list['name'] as String? ?? 'القائمة',
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(14), child: ToolsUi.searchField(controller: _search, hint: 'أضف منتجات للقائمة...', onChanged: (v) => setState(() => _results = SupabaseService.cachedProducts.where((p) => p.name.contains(v)).take(15).toList()))),
        SizedBox(height: 140, child: ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), itemCount: _results.length, itemBuilder: (c, i) {
          final p = _results[i];
          return Container(
            width: 130,
            margin: const EdgeInsets.only(left: 8),
            child: ToolsUi.card(
              onTap: () async {
                await FeatureService.addListItem(widget.list['id'] as String, {'product_id': p.id, 'name': p.name, 'price': p.price, 'unit': p.unit, 'image_url': p.imageUrl, 'qty': 1});
                _load();
              },
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const Spacer(),
                Text('${p.price} ريال', style: ToolsUi.price),
              ]),
            ),
          );
        })),
        const Divider(),
        Expanded(child: _items.isEmpty ? ToolsUi.empty(Icons.list_alt, 'القائمة فارغة', 'أضف منتجات من الشريط بالأعلى') : ListView.builder(itemCount: _items.length, itemBuilder: (c, i) {
          final it = _items[i];
          return ListTile(
            dense: true,
            title: Text(it['name'] as String, style: ToolsUi.body),
            subtitle: Text('${it['price']} ريال × ${it['qty']}', style: ToolsUi.sub),
            trailing: IconButton(icon: Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary), onPressed: () async { await FeatureService.deleteListItem(it['id'] as String); _load(); }),
          );
        })),
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), child: ToolsUi.primaryButton(label: 'أضف كل القائمة للسلة', icon: Icons.add_shopping_cart_rounded, onTap: _items.isEmpty ? null : () async {
          for (final it in _items) {
            CartAdapter.add(AiBridge.cart, FeatureService.productFromRow(it), (it['qty'] as num?)?.toInt() ?? 1);
          }
          if (mounted) ToolsUi.toast(context, 'أُضيفت القائمة كاملة للسلة');
        })),
      ]),
    );
  }
}