import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/feature_service.dart';
import 'tools_theme.dart';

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
    if (_loading) return ToolsUi.scaffold(title: 'دفتر الحساب', body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
    if (_acc == null || _acc!['enabled'] != true) {
      return ToolsUi.scaffold(title: 'دفتر الحساب', body: ToolsUi.empty(Icons.account_balance_wallet_outlined, 'دفتر الحساب غير مفعّل لحسابك', 'ميزة للعملاء المميزين يفعّلها المتجر يدوياً بثقة متبادلة'));
    }
    final balance = (_acc!['balance'] as num?)?.toDouble() ??
        _entries.fold<double>(0, (s, e) => s + ((e['amount'] as num).toDouble() * (e['kind'] == 'settlement' ? -1 : 1)));
    return ToolsUi.scaffold(
      title: 'دفتر الحساب',
      body: Column(children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            Text('الرصيد المستحق عليك', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white70, fontSize: 12)),
            Text('${balance.toStringAsFixed(0)} ريال', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
            Text('حدك الشهري: ${_acc!['monthly_limit']} ريال', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white70, fontSize: 11)),
          ]),
        ),
        Expanded(child: ListView.builder(itemCount: _entries.length, itemBuilder: (c, i) {
          final e = _entries[i];
          final settle = e['kind'] == 'settlement';
          final dt = DateTime.parse(e['created_at'] as String).toLocal();
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: ToolsUi.card(child: Row(children: [
              ToolsUi.iconTile(settle ? Icons.handshake_rounded : Icons.receipt_rounded),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(settle ? 'تصفية حساب' : '${e['note'] ?? e['order_id'] ?? 'حركة على الحساب'}', style: ToolsUi.body),
                Text('${dt.year}/${dt.month}/${dt.day} — ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}', style: ToolsUi.sub),
              ])),
              Text('${settle ? '-' : '+'}${e['amount']} ريال', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w800, color: settle ? AppColors.primary : AppColors.textPrimary)),
            ])),
          );
        })),
      ]),
    );
  }
}