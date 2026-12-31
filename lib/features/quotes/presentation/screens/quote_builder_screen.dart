import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../home/data/models/product.dart';
import '../../data/models/quote_model.dart';
import '../../quotes_controller.dart';
import 'quote_preview_screen.dart';
import '../../../../core/utils/format.dart';

class QuoteBuilderScreen extends StatefulWidget {
  final QuotesController controller;
  final Map<String, int> initialQuantities;

  QuoteBuilderScreen({
    super.key,
    required this.controller,
    this.initialQuantities = const {},
  });

  @override
  State<QuoteBuilderScreen> createState() => _QuoteBuilderScreenState();
}

class _QuoteBuilderScreenState extends State<QuoteBuilderScreen> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _note = TextEditingController();
  final Map<String, int> _quantities = {};
  List<Product> _products = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _quantities.addAll(widget.initialQuantities);
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final products = SupabaseService.cachedProducts.isNotEmpty
          ? SupabaseService.cachedProducts
          : await SupabaseService.fetchProducts();
      if (!mounted) return;
      setState(() {
        _products = products;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _note.dispose();
    super.dispose();
  }

  List<Product> get _filtered => _products
      .where((p) => _query.isEmpty || p.name.contains(_query))
      .toList();

  int get _selectedCount => _quantities.values.fold(0, (a, b) => a + b);

  double get _subtotal {
    double sum = 0;
    for (final p in _products) {
      final q = _quantities[p.id] ?? 0;
      if (q > 0) sum += p.price * q;
    }
    return sum;
  }

  void _change(Product p, int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      final next = (_quantities[p.id] ?? 0) + delta;
      if (next <= 0) {
        _quantities.remove(p.id);
      } else {
        _quantities[p.id] = next;
      }
    });
  }

  Future<void> _continue() async {
    final items = <QuoteItem>[];
    for (final p in _products) {
      final q = _quantities[p.id] ?? 0;
      if (q > 0) {
        items.add(QuoteItem(productId: p.id, name: p.name, unit: p.unit, price: p.price, quantity: q));
      }
    }
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('اختر صنفًا واحدًا على الأقل.')));
      return;
    }
    final quote = await widget.controller.create(
      items: items,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (!mounted) return;
    if (quote == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل حفظ العرض، حاول مجددًا.')));
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => QuotePreviewScreen(quote: quote)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('عرض سعر جديد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator())
                : ListView(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
                    children: [
                      if (widget.initialQuantities.isNotEmpty) ...[
                        Container(
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.shopping_cart_outlined, size: 18, color: AppColors.primary),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'تم تعبئة الأصناف من سلتك — عدّل الكميات كما تريد. سلتك تبقى كما هي.',
                                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary, height: 1.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 12),
                      ],
                      TextField(
                        controller: _search,
                        onChanged: (v) => setState(() => _query = v.trim()),
                        decoration: InputDecoration(
                          hintText: 'ابحث عن صنف...',
                          hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
                          prefixIcon: Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.divider)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary)),
                        ),
                      ),
                      SizedBox(height: 12),
                      for (final p in _filtered) _productRow(p),
                      SizedBox(height: 6),
                      TextField(
                        controller: _note,
                        decoration: InputDecoration(
                          hintText: 'ملاحظة اختيارية تظهر أسفل المستند',
                          hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary),
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.divider)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.primary)),
                        ),
                      ),
                    ],
                  ),
          ),
          _bottomBar(),
        ],
      ),
    );
  }

  Widget _productRow(Product p) {
    final q = _quantities[p.id] ?? 0;
    return Container(
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: q > 0 ? AppColors.primary.withValues(alpha: 0.05) : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: q > 0 ? AppColors.primary : AppColors.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                SizedBox(height: 2),
                Text('${p.price.toMoney()} ${AppConstants.currency} • ${p.unit}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Container(
            height: 44,
            decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.divider)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _change(p, -1),
                  child: SizedBox(width: 44, height: 44, child: Center(child: Icon(Icons.remove, size: 16, color: AppColors.primary))),
                ),
                SizedBox(width: 28, child: Text('$q', textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _change(p, 1),
                  child: SizedBox(width: 44, height: 44, child: Center(child: Icon(Icons.add, size: 16, color: AppColors.primary))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$_selectedCount صنف محدد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                Text('${_subtotal.toMoney()} ${AppConstants.currency}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
          ),
          GestureDetector(
            onTap: widget.controller.busy ? null : _continue,
            child: Container(
              height: 48,
              padding: EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: widget.controller.busy
                  ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text('حفظ ومعاينة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}