import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/cart_adapter.dart';
import '../../core/services/feature_service.dart';
import '../../core/services/supabase_service.dart';
import '../home/data/models/product.dart';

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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('كود غير صحيح أو سلة مغلقة')));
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ اعتُمدت سلة البيت ونزلت في سلتك')));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    if (_cart == null) {
      return Scaffold(appBar: AppBar(title: const Text('👨‍👩‍👧 سلة البيت المشتركة')), body: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('افتح سلة عائلية وشارك الكود مع أهل البيت — يضيفون من جوالاتهم وأنت تراجع وتعتمد.', textAlign: TextAlign.center, style: TextStyle(height: 1.6)),
        const SizedBox(height: 20),
        FilledButton.icon(onPressed: _create, icon: const Icon(Icons.add_home_rounded), label: const Text('افتح سلة عائلية جديدة')),
        const SizedBox(height: 24),
        TextField(controller: _code, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'أو أدخل كود سلة موجودة', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: _join, child: const Text('انضم للسلة')),
      ])));
    }
    final total = _items.fold<double>(0, (s, i) => s + ((i['price'] as num?)?.toDouble() ?? 0) * ((i['qty'] as num?)?.toInt() ?? 1));
    return Scaffold(
      appBar: AppBar(title: Text('👨‍👩‍👧 ${_cart!['name']}'), actions: [
        IconButton(tooltip: 'نسخ الكود', icon: const Icon(Icons.copy_rounded), onPressed: () {
          Clipboard.setData(ClipboardData(text: _cart!['code'] as String));
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('الكود: ${_cart!['code']} — انسخه وشاركه')));
        }),
      ]),
      body: Column(children: [
        Container(width: double.infinity, color: t.primaryColor.withOpacity(0.1), padding: const EdgeInsets.all(10), child: Text('كود المشاركة: ${_cart!['code']}  •  ${_items.length} صنف  •  ${total.toStringAsFixed(0)} ر.ي', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
        Padding(padding: const EdgeInsets.all(10), child: TextField(controller: _search, decoration: const InputDecoration(hintText: 'أضف غرضاً للسلة العائلية...', prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => _results = SupabaseService.cachedProducts.where((p) => p.name.contains(v)).take(12).toList()))),
        SizedBox(height: 120, child: ListView.builder(scrollDirection: Axis.horizontal, itemCount: _results.length, itemBuilder: (c, i) {
          final p = _results[i];
          return Container(width: 120, margin: const EdgeInsets.only(left: 8), child: Card(child: InkWell(onTap: () => _add(p), child: Padding(padding: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)), const Spacer(), Text('${p.price}', style: TextStyle(fontSize: 11, color: t.primaryColor))])))));
        })),
        Expanded(child: ListView.builder(itemCount: _items.length, itemBuilder: (c, i) {
          final it = _items[i];
          return ListTile(dense: true, title: Text(it['name'] as String), subtitle: Text('${it['price']} ر.ي × ${it['qty']}'), trailing: _owner ? IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () => FeatureService.familyRemove(it['id'] as String)) : null);
        })),
        if (_owner) Padding(padding: const EdgeInsets.all(14), child: FilledButton.icon(onPressed: _items.isEmpty ? null : _approve, icon: const Icon(Icons.verified_rounded), label: const Text('اعتمد السلة وأنزلها في سلتك'))),
      ]),
    );
  }
}