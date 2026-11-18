import 'package:flutter/material.dart';
import '../../core/services/feature_service.dart';

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});
  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  Map<String, dynamic>? _acc;
  List<Map<String, dynamic>> _entries = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final a = await FeatureService.myCredit();
    final e = await FeatureService.myLedger();
    if (mounted) setState(() { _acc = a; _entries = e; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    if (_loading) return Scaffold(appBar: AppBar(title: const Text('📒 دفتر الحساب')), body: const Center(child: CircularProgressIndicator()));
    if (_acc == null || _acc!['enabled'] != true) {
      return Scaffold(appBar: AppBar(title: const Text('📒 دفتر الحساب')), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('📒', style: TextStyle(fontSize: 48)), const SizedBox(height: 12), const Text('دفتر الحساب الآجل غير مفعّل لحسابك', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 8), Text('هذه ميزة للعملاء المميزين يفعّلها المتجر يدوياً بثقة متبادلة.', textAlign: TextAlign.center, style: TextStyle(color: t.hintColor, fontSize: 12, height: 1.6))]))));
    }
    final balance = _entries.fold<double>(0, (s, e) => s + ((e['amount'] as num).toDouble() * (e['kind'] == 'settlement' ? -1 : 1)));
    return Scaffold(
      appBar: AppBar(title: const Text('📒 دفتر الحساب')),
      body: Column(children: [
        Container(width: double.infinity, margin: const EdgeInsets.all(14), padding: const EdgeInsets.all(18), decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: LinearGradient(colors: [t.primaryColor, t.primaryColor.withOpacity(0.7)])), child: Column(children: [
          const Text('الرصيد المستحق عليك', style: TextStyle(color: Colors.white70, fontSize: 12)),
          Text('${balance.toStringAsFixed(0)} ر.ي', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
          Text('حدك الشهري: ${_acc!['monthly_limit']} ر.ي', style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ])),
        Expanded(child: ListView.builder(itemCount: _entries.length, itemBuilder: (c, i) {
          final e = _entries[i];
          final settle = e['kind'] == 'settlement';
          final dt = DateTime.parse(e['created_at'] as String).toLocal();
          return ListTile(dense: true, leading: Icon(settle ? Icons.handshake_rounded : Icons.receipt_rounded, color: settle ? Colors.green : t.primaryColor), title: Text(settle ? 'تصفية حساب' : 'طلب ${e['order_id'] ?? ''}'), subtitle: Text('${dt.year}/${dt.month}/${dt.day} — ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}'), trailing: Text('${settle ? '-' : '+'}${e['amount']} ر.ي', style: TextStyle(fontWeight: FontWeight.w800, color: settle ? Colors.green : null)));
        })),
      ]),
    );
  }
}