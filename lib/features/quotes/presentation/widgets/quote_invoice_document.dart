import '../../../../core/branch_service.dart';
import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../store_info/data/models/store_info.dart';
import '../../data/models/quote_model.dart';

const Color _brand = Color(0xFFC2185B);
const Color _brandDark = Color(0xFF8E1043);
const Color _ink = Color(0xFF1A1A1A);
const Color _inkSoft = Color(0xFF5F6672);
const Color _line = Color(0xFFE3E0E4);
const Color _band = Color(0xFFF7F3F5);
const Color _rowAlt = Color(0xFFFBF8FA);

String _ar(String value) {
  const map = ['٠','١','٢','٣','٤','٥','٦','٧','٨','٩'];
  return value.split('').map((c) {
    final d = int.tryParse(c);
    return d == null ? c : map[d];
  }).join();
}

String _date(DateTime d) => _ar('${d.day}/${d.month}/${d.year}');

String _money(double v) => _ar(v.toStringAsFixed(2));

class QuoteInvoiceDocument extends StatelessWidget {
  final QuoteModel quote;
  final StoreInfo store;

  const QuoteInvoiceDocument({
    super.key,
    required this.quote,
    required this.store,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            _buildMetaBand(),
            _buildTable(),
            _buildTotals(),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_brand, _brandDark],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
            ),
            child: ClipOval(
              child: Image.asset(
                BranchService.selected.logoUrl,
                fit: BoxFit.cover, cacheWidth: 248, frameBuilder: (context, child, frame, wasSynchronouslyLoaded) => frame == null ? const Icon(Icons.shopping_bag_outlined, size: 30, color: _brand) : child,
                errorBuilder: (context, error, stack) => const Icon(
                  Icons.shopping_bag_outlined,
                  size: 30,
                  color: _brand,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.name,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  store.tagline,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  store.address,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 9.5,
                    color: Colors.white.withValues(alpha: 0.85),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'عرض سعر',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _brand,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                quote.numberLabel,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaBand() {
    return Container(
      color: _band,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Expanded(child: _meta('تاريخ الإصدار', _date(quote.createdAt))),
          Expanded(child: _meta('عدد الأصناف', _ar('${quote.items.length}'))),
          Expanded(child: _meta('هاتف المحل', _ar(store.shopPhone))),
        ],
      ),
    );
  }

  Widget _meta(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: _inkSoft,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
      ],
    );
  }

  Widget _buildTable() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _brand,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Expanded(flex: 4, child: Text('الصنف', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white))),
                Expanded(flex: 2, child: Text('الكمية', textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white))),
                Expanded(flex: 2, child: Text('السعر', textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white))),
                Expanded(flex: 2, child: Text('الإجمالي', textAlign: TextAlign.end, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white))),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < quote.items.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: i.isEven ? _rowAlt : Colors.white,
                border: Border(bottom: BorderSide(color: _line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quote.items[i].name,
                          style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: _ink),
                        ),
                        if (quote.items[i].unit.isNotEmpty)
                          Text(
                            quote.items[i].unit,
                            style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 9.5, fontWeight: FontWeight.w500, color: _inkSoft),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _ar('${quote.items[i].quantity}'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: _ink),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _money(quote.items[i].price),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, fontWeight: FontWeight.w600, color: _inkSoft),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _money(quote.items[i].lineTotal),
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w800, color: _ink),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTotals() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_band, Color(0xFFF2E8ED)],
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _brand.withValues(alpha: 0.35), width: 1.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'الإجمالي النهائي',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
            Text(
              '${_money(quote.total)} ${AppConstants.currency}',
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _brandDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (quote.note != null && quote.note!.isNotEmpty) ...[
            Text(
              'ملاحظة: ${quote.note}',
              style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w600, color: _inkSoft, height: 1.6),
            ),
            const SizedBox(height: 8),
          ],
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _brand.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _brand.withValues(alpha: 0.2)),
            ),
            child: const Text(
              'هذا عرض سعر وليس فاتورة ضريبية — أسعار الأصناف كما هي معلنة لدى المحل.',
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10, fontWeight: FontWeight.w600, color: _brandDark, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}
