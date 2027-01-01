import 'dart:io';
import '../../core/app_constants.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/feature_service.dart';
import 'tools_theme.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});
  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  List<Map<String, dynamic>> _inv = [];
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final i = await FeatureService.myInvoices();
    if (mounted) setState(() { _inv = i; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return ToolsUi.scaffold(
      title: 'فواتيري',
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _inv.isEmpty
              ? ToolsUi.empty(Icons.receipt_long_outlined, 'لا فواتير بعد', 'تكتمل فواتيرك هنا تلقائياً عند تجهيز طلبك')
              : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), itemCount: _inv.length, itemBuilder: (c, i) {
                  final v = _inv[i];
                  final p = Map<String, dynamic>.from(v['payload'] as Map);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ToolsUi.card(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceView(inv: v))),
                      child: Row(children: [
                        ToolsUi.iconTile(Icons.receipt_long_rounded),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('فاتورة ${v['order_id']}', style: ToolsUi.title),
                          const SizedBox(height: 3),
                          Text('${p['total']} ريال — ${v['payment_method'] == 'credit' ? 'على الحساب' : v['payment_method'] == 'deposit' ? 'إيداع' : 'نقداً'}', style: ToolsUi.sub),
                        ])),
                        Icon(Icons.chevron_left, color: AppColors.textSecondary),
                      ]),
                    ),
                  );
                }),
    );
  }
}

class InvoiceView extends StatefulWidget {
  final Map<String, dynamic> inv;
  const InvoiceView({super.key, required this.inv});
  @override
  State<InvoiceView> createState() => _InvoiceViewState();
}

class _InvoiceViewState extends State<InvoiceView> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final boundary = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/invoice_${widget.inv['id']}.png');
      await f.writeAsBytes(bytes!.buffer.asUint8List());
      await Share.shareXFiles([XFile(f.path)], text: 'فاتورة ${AppConstants.branchShortName} ${widget.inv['order_id']}');
    } catch (e) {
      if (mounted) ToolsUi.toast(context, 'تعذر التصدير: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = Map<String, dynamic>.from(widget.inv['payload'] as Map);
    final items = List<Map<String, dynamic>>.from(p['items'] as List? ?? []);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('فاتورة ${widget.inv['order_id']}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        actions: [IconButton(onPressed: _busy ? null : _share, icon: _busy ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)) : Icon(Icons.share_rounded, color: AppColors.primary))],
      ),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: RepaintBoundary(key: _key, child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 2)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Icon(Icons.shopping_bag_rounded, size: 30, color: AppColors.primary), const SizedBox(width: 10), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p['store_name'] as String? ?? '${AppConstants.branchShortName} للتموينات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary, fontFamily: AppTextStyles.fontFamily)), const Text('فاتورة ضريبية مبسطة', style: TextStyle(fontSize: 10, color: Colors.black54))])]),
          const Divider(height: 24),
          Text('رقم الطلب: ${widget.inv['order_id']}', style: const TextStyle(fontSize: 12, color: Colors.black87)),
          Text('التاريخ: ${p['date'] ?? ''}', style: const TextStyle(fontSize: 12, color: Colors.black87)),
          Text('العميل: ${p['customer'] ?? ''}', style: const TextStyle(fontSize: 12, color: Colors.black87)),
          const Divider(height: 24),
          for (final it in items)
            Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
              Expanded(child: Text(it['name'] as String, style: const TextStyle(fontSize: 12, color: Colors.black87))),
              Text('×${it['qty']}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(width: 10),
              Text('${it['line_total']} ريال', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87)),
            ])),
          const Divider(height: 24),
          Row(children: [const Expanded(child: Text('الإجمالي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.black))), Text('${p['total']} ريال', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primary, fontFamily: AppTextStyles.fontFamily))]),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Text(widget.inv['payment_method'] == 'credit' ? 'على الحساب (آجل موثق)' : widget.inv['payment_method'] == 'deposit' ? 'إيداع بنكي' : 'نقداً عند الاستلام', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87, fontFamily: AppTextStyles.fontFamily))),
          const SizedBox(height: 12),
          Text('شكراً لتسوقك من ${AppConstants.branchShortName}', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
      ))),
    );
  }
}