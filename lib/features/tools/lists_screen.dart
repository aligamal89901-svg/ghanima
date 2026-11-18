import 'package:flutter/material.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/cart_adapter.dart';
import '../../core/services/feature_service.dart';
import '../../core/services/supabase_service.dart';
import '../home/data/models/product.dart';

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
    String emoji = '🛒';
    final ok = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (c, setS) => AlertDialog(
      title: const Text('قائمة جديدة'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(hintText: 'مثال: مقاضي الأسبوع')),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [for (final e in ['🛒', '🎉', '🥦', '', '🧀']) ChoiceChip(label: Text(e, style: const TextStyle(fontSize: 18)), selected: emoji == e, onSelected: (_) => setS(() => emoji = e))]),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('إنشاء'))],
    )));
    if (ok == true && name.text.trim().isNotEmpty) {
      await FeatureService.createList(name.text.trim(), emoji);
      _load();
    }
  }

  Future<void> _addAll(Map<String, dynamic> list) async {
    final items = await FeatureService.listItems(list['id'] as String);
    final cart = AiBridge.cart;
    if (cart != null) {
      for (final it in items) {
        CartAdapter.add(cart, FeatureService.productFromRow(it), (it['qty'] as num?)?.toInt() ?? 1);
      }
    }
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ أُضيفت قائمة "${list['name']}" كاملة للسلة')));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('📋 قوائمي الجاهزة')),
      floatingActionButton: FloatingActionButton.extended(onPressed: _create, icon: const Icon(Icons.add), label: const Text('قائمة جديدة')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _lists.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('🛒', style: TextStyle(fontSize: 48)), const SizedBox(height: 10), Text('لا قوائم بعد', style: TextStyle(color: t.hintColor)), const SizedBox(height: 6), Text('أنشئ "مقاضي الأسبوع" وأضفها بضغطة', style: TextStyle(color: t.hintColor, fontSize: 12))]))
              : ListView.builder(padding: const EdgeInsets.all(14), itemCount: _lists.length, itemBuilder: (c, i) {
                  final l = _lists[i];
                  return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), child: ListTile(
                    leading: Text(l['emoji'] as String? ?? '🛒', style: const TextStyle(fontSize: 26)),
                    title: Text(l['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => ListDetailScreen(list: l)));
                      _load();
                    },
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(tooltip: 'أضف الكل للسلة', icon: Icon(Icons.add_shopping_cart_rounded, color: t.primaryColor), onPressed: () => _addAll(l)),
                      IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () async { await FeatureService.deleteList(l['id'] as String); _load(); }),
                    ]),
                  ));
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
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('${widget.list['emoji']} ${widget.list['name']}')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(controller: _search, decoration: const InputDecoration(hintText: 'أضف منتجات للقائمة...', prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => _results = SupabaseService.cachedProducts.where((p) => p.name.contains(v)).take(15).toList()))),
        SizedBox(height: 150, child: ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), itemCount: _results.length, itemBuilder: (c, i) {
          final p = _results[i];
          return Container(width: 130, margin: const EdgeInsets.only(left: 8), child: Card(child: InkWell(onTap: () async { await FeatureService.addListItem(widget.list['id'] as String, {'product_id': p.id, 'name': p.name, 'price': p.price, 'unit': p.unit, 'qty': 1}); _load(); }, child: Padding(padding: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)), const Spacer(), Text('${p.price} ر.ي', style: TextStyle(fontSize: 11, color: t.primaryColor))])))));
        })),
        const Divider(),
        Expanded(child: _items.isEmpty ? const Center(child: Text('القائمة فارغة — أضف من الأعلى')) : ListView.builder(itemCount: _items.length, itemBuilder: (c, i) {
          final it = _items[i];
          return ListTile(dense: true, title: Text(it['name'] as String), subtitle: Text('${it['price']} ر.ي × ${it['qty']}'), trailing: IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: () async { await FeatureService.deleteListItem(it['id'] as String); _load(); }));
        })),
      ]),
    );
  }
}