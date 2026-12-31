import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/quote_model.dart';
import '../../quotes_controller.dart';
import '../widgets/spotlight_tour.dart';
import 'quote_builder_screen.dart';
import 'quote_preview_screen.dart';

class QuotesScreen extends StatefulWidget {
  final QuotesController controller;
  final bool isActive;

  QuotesScreen({
    super.key,
    required this.controller,
    this.isActive = false,
  });

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  final GlobalKey _newQuoteKey = GlobalKey();
  final GlobalKey _listKey = GlobalKey();
  bool _tourStarted = false;

  @override
  void initState() {
    super.initState();
    widget.controller.load();
    if (widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startTour());
    }
  }

  @override
  void didUpdateWidget(covariant QuotesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startTour());
    }
  }

  Future<void> _startTour() async {
    if (_tourStarted) return;
    _tourStarted = true;
    await widget.controller.load();
    if (!mounted) return;
    if (widget.controller.items.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('quotes_tour_seen_v3', true);
      return;
    }
    await SpotlightTour.show(
      context,
      prefsKey: 'quotes_tour_seen_v3',
      steps: [
        TourStep(
          title: 'مرحبًا بك في عروض الأسعار',
          description: 'هنا تجهّز قائمة بأصناف ${AppConstants.storeName} وأسعارها، وتحفظها لتعود إليها متى شئت، وتشاركها كصورة أو ملف PDF مع من تريد.',
        ),
        TourStep(
          key: _newQuoteKey,
          radius: 16,
          title: 'ابدأ عرضًا جديدًا',
          description: 'بالضغط على هذا الزر تنتقل إلى صفحة الأصناف: حدّد الكمية المطلوبة لكل صنف، ثم احفظ ليُبنى المستند تلقائيًا بإجمالي دقيق.',
        ),
        TourStep(
          key: _listKey,
          radius: 18,
          title: 'عروضك المحفوظة',
          description: 'تظهر هنا عروضك السابقة برقمها وتاريخها وإجماليها. اضغط أي عرض لمعاينته ومشاركته، أو احذفه عند الحاجة.',
        ),
      ],
      finalTitle: 'لماذا عروض الأسعار؟',
      finalDescription: 'للمقارنة بين المحلات قبل الشراء، أو لإرسال قائمة الأصناف لمن يتسوّق نيابة عنك — مستند أنيق باسم المحل وأسعاره، جاهز للمشاركة لحظة حفظه.',
    );
  }

  String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

  Future<void> _confirmDelete(QuoteModel quote) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('حذف عرض السعر', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: Text('سيتم حذف العرض ${quote.numberLabel} نهائيًا.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text('حذف', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F)))),
        ],
      ),
    );
    if (ok == true) await widget.controller.remove(quote.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.of(context).maybePop()), 
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('عروض الأسعار', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        actions: [
          IconButton(icon: Icon(Icons.refresh, color: AppColors.primary), onPressed: () => widget.controller.refresh()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: _newQuoteKey,
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => QuoteBuilderScreen(controller: widget.controller)),
        ),
        icon: Icon(Icons.add, color: Colors.white),
        label: Text('عرض سعر جديد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, child) {
          final items = widget.controller.items;
          if (widget.controller.loading) {
            return Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return Center(
              key: _listKey,
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
                      child: Icon(Icons.request_quote_outlined, size: 44, color: AppColors.primary),
                    ),
                    SizedBox(height: 16),
                    Text('لا توجد عروض أسعار بعد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    SizedBox(height: 6),
                    Text('أنشئ أول عرض سعر وشاركه للمقارنة.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            key: _listKey,
            padding: EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: items.length,
            separatorBuilder: (context, index) => SizedBox(height: 12),
            itemBuilder: (context, index) => _card(items[index]),
          );
        },
      ),
    );
  }

  Widget _card(QuoteModel quote) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => QuotePreviewScreen(quote: quote)),
      ),
      child: Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: Offset(0, 4)),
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
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.request_quote_outlined, size: 20, color: AppColors.primary),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(quote.numberLabel, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      SizedBox(height: 2),
                      Text('${_date(quote.createdAt)} • ${quote.items.length} صنف', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _confirmDelete(quote),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: Color(0xFFD32F2F).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                    child: Icon(Icons.delete_outline, size: 16, color: Color(0xFFD32F2F)),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Text('الإجمالي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                Spacer(),
                Text(AppConstants.formatMoney(quote.total), style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}