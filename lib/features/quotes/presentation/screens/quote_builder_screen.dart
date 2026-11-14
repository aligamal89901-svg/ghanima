import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../home/data/models/product.dart';
import '../../data/models/quote_model.dart';
import '../../quotes_controller.dart';
import 'quote_preview_screen.dart';

class QuoteBuilderScreen extends StatefulWidget {
  final QuotesController controller;

  const QuoteBuilderScreen({super.key, required this.controller});

  @override
  State<QuoteBuilderScreen> createState() => _QuoteBuilderScreenState();
}

class _QuoteBuilderScreenState extends State<QuoteBuilderScreen> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _discount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  final Map<String, int> _quantities = {};
  List<Product> _products = [];
  bool _loading = true;
  int _validDays = 7;
  String _query = '';

  @override
  void initState() {
    super.initState();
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
    _discount.dispose();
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

  Future<void> _continue() async {
    final items = <QuoteItem>[];
    for (final p in _products) {
      final q = _quantities[p.id] ?? 0;
      if (q > 0) {
        items.add(QuoteItem(productId: p.id, name: p.name, unit: p.unit, price: p.price, quantity: q));
      }
    }
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اختر صنفًا واحدًا على الأقل.')));
      return;
    }
    final discount = double.tryParse(_discount.text.trim()) ?? 0;
    final quote = await widget.controller.create(
      items: items,
      validDays: _validDays,
      discountPercent: discount.clamp(0, 90),
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (!mounted) return;
    if (quote == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل حفظ العرض، حاول مجددًا.')));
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
        title: const Text('عرض سعر جديد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    children: [
                      _optionsCard(),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _search,
                        onChanged: (v) => setState(() => _query = v.trim()),
                        decoration: InputDecoration(
                          hintText: 'ابحث عن صنف...',
                          hintStyle: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
                          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.divider)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final p in _filtered) _productRow(p),
                    ],
                  ),
          ),
          _bottomBar(),
        ],
      ),
    );
  }

  Widget _optionsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('خيارات العرض', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(child: Text('مدة الصلاحية', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.divider)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _validDays,
                    items: const [
                      DropdownMenuItem(value: 3, child: Text('3 أيام', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12))),
                      DropdownMenuItem(value: 7, child: Text('7 أيام', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12))),
                      DropdownMenuItem(value: 14, child: Text('14 يومًا', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12))),
                      DropdownMenuItem(value: 30, child: Text('30 يومًا', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12))),
                    ],
                    onChanged: (v) => setState(() => _validDays = v ?? 7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _discount,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: 'خصم اختياري (٪)',
              hintStyle: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.divider)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primary)),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            decoration: InputDecoration(
              hintText: 'ملاحظة اختيارية تظهر أسفل العرض',
              hintStyle: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.divider)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primary)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _productRow(Product p) {
    final q = _quantities[p.id] ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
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
                Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text('${p.price.toStringAsFixed(2)} ${AppConstants.currency} • ${p.unit}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.divider)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => setState(() {
                    if (q > 0) _quantities[p.id] = q - 1;
                  }),
                  child: const SizedBox(width: 34, height: 34, child: Icon(Icons.remove, size: 16, color: AppColors.primary)),
                ),
                SizedBox(width: 26, child: Text('$q', textAlign: TextAlign.center, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
                GestureDetector(
                  onTap: () => setState(() => _quantities[p.id] = q + 1),
                  child: const SizedBox(width: 34, height: 34, child: Icon(Icons.add, size: 16, color: AppColors.primary)),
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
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
                Text('$_selectedCount صنف محدد', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                Text('${_subtotal.toStringAsFixed(2)} ${AppConstants.currency}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
          ),
          GestureDetector(
            onTap: widget.controller.busy ? null : _continue,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: widget.controller.busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('حفظ ومعاينة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}