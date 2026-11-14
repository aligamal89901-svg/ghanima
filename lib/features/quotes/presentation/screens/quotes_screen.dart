import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/quote_model.dart';
import '../../quotes_controller.dart';
import '../widgets/spotlight_tour.dart';
import 'quote_builder_screen.dart';
import 'quote_preview_screen.dart';

class QuotesScreen extends StatefulWidget {
  final QuotesController controller;

  const QuotesScreen({super.key, required this.controller});

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  final GlobalKey _newQuoteKey = GlobalKey();
  final GlobalKey _listKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.controller.load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startTour());
  }

  Future<void> _startTour() async {
    await SpotlightTour.show(
      context,
      prefsKey: 'quotes_tour_seen_v1',
      steps: [
        TourStep(
          key: _newQuoteKey,
          circle: true,
          title: 'أنشئ عرض سعر جديد',
          description: 'من هنا تختار الأصناف والكميات وتحدد مدة الصلاحية والخصم، ثم تحفظ العرض.',
        ),
        TourStep(
          key: _listKey,
          title: 'عروضك المحفوظة',
          description: 'كل عرض تحفظه يظهر هنا برقمه وتاريخه وإجماليه وحالة صلاحيته. اضغط عليه لمعاينته ومشاركته.',
        ),
      ],
      finalTitle: 'أين أنت وما الفائدة؟',
      finalDescription: 'أنت في صفحة عروض الأسعار: جهّز قائمة أصناف بأسعارها من تموينات غنيمة وشاركها كصورة أو PDF للمقارنة بين المحلات، أو أرسلها لمن يطلب عنك الشراء. بدون اسم عميل — فقط أصناف وأسعار المحل.',
    );
  }

  String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

  Future<void> _confirmDelete(QuoteModel quote) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('حذف عرض السعر', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: Text('سيتم حذف العرض ${quote.numberLabel} نهائيًا.', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('حذف', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F)))),
        ],
      ),
    );
    if (ok == true) await widget.controller.remove(quote.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('عروض الأسعار', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: AppColors.primary), onPressed: () => widget.controller.refresh()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: _newQuoteKey,
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => QuoteBuilderScreen(controller: widget.controller)),
        ),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('عرض سعر جديد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, child) {
          final items = widget.controller.items;
          if (widget.controller.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return Center(
              key: _listKey,
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
                      child: const Icon(Icons.request_quote_outlined, size: 44, color: AppColors.primary),
                    ),
                    const SizedBox(height: 16),
                    const Text('لا توجد عروض أسعار بعد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 6),
                    const Text('أنشئ أول عرض سعر وشاركه للمقارنة.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            key: _listKey,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _card(items[index]),
          );
        },
      ),
    );
  }

  Widget _card(QuoteModel quote) {
    final expired = quote.isExpired;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => QuotePreviewScreen(quote: quote)),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: expired ? AppColors.background : AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.request_quote_outlined, size: 20, color: expired ? AppColors.textSecondary : AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(quote.numberLabel, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      const SizedBox(height: 2),
                      Text('${_date(quote.createdAt)} • ${quote.items.length} صنف', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (expired ? const Color(0xFFD32F2F) : const Color(0xFF2E9E63)).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(expired ? 'منتهي' : 'ساري', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10, fontWeight: FontWeight.w700, color: expired ? const Color(0xFFD32F2F) : const Color(0xFF2E9E63))),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => _confirmDelete(quote),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: const Color(0xFFD32F2F).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.delete_outline, size: 16, color: Color(0xFFD32F2F)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('ساري حتى ${_date(quote.validUntil)}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                const Spacer(),
                Text('${quote.total.toStringAsFixed(2)} ${AppConstants.currency}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}