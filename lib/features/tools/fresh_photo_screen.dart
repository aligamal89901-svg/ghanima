import 'package:flutter/material.dart';
import '../../core/services/feature_service.dart';
import '../../core/services/supabase_service.dart';

class FreshPhotoScreen extends StatefulWidget {
  const FreshPhotoScreen({super.key});
  @override
  State<FreshPhotoScreen> createState() => _FreshPhotoScreenState();
}

class _FreshPhotoScreenState extends State<FreshPhotoScreen> {
  List<Map<String, dynamic>> _reqs = [];
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final r = await FeatureService.myFresh();
    if (mounted) setState(() { _reqs = r; _loading = false; });
  }

  Future<void> _request(BuildContext context, String id, String name) async {
    final messenger = ScaffoldMessenger.of(context);
    await FeatureService.requestFresh(id, name);
    await _load();
    if (mounted) messenger.showSnackBar(const SnackBar(content: Text('✅ طلب الصورة أُرسل للمجهز')));
  }

  void _preview(BuildContext context, String url) {
    showDialog(context: context, builder: (_) => Dialog(child: Image.network(url)));
  }

  @override
  Widget build(BuildContext context) {
    final produce = SupabaseService.cachedProducts.where((p) => p.name.contains('خضار') || p.name.contains('فواكه') || p.name.contains('طماط') || p.name.contains('موز') || p.name.contains('تفاح')).toList();
    return Scaffold(appBar: AppBar(title: const Text('🍅 صورة الطازج')), body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(14), children: [
      const Text('اطلب صورة سريعة من كاميرا المجهز لترى جودة الصنف اليوم قبل اعتماده.', style: TextStyle(height: 1.6, fontSize: 13)),
      const SizedBox(height: 12),
      for (final p in (produce.isEmpty ? SupabaseService.cachedProducts.take(8).toList() : produce))
        Card(child: ListTile(dense: true, title: Text(p.name), trailing: FilledButton.tonal(onPressed: () => _request(context, p.id, p.name), child: const Text('اطلب صورة')))),
      const Divider(height: 30),
      const Text('طلباتي السابقة', style: TextStyle(fontWeight: FontWeight.w800)),
      for (final r in _reqs)
        Card(child: ListTile(dense: true, title: Text(r['product_name'] as String), subtitle: Text(r['status'] == 'done' ? 'وصلت الصورة ✅' : 'بانتظار المجهز...'), trailing: r['image_url'] != null ? IconButton(icon: const Icon(Icons.image_rounded), onPressed: () => _preview(context, r['image_url'] as String)) : const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))),
    ]));
  }
}