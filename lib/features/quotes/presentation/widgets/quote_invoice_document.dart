import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../store_info/data/models/store_info.dart';
import '../../data/models/quote_model.dart';

String _ar(String value) {
  const map = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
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
          colors: [AppColors.primary, AppColors.primaryDark],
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
                'assets/images/store_logo.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => const Icon(
                  Icons.shopping_bag_outlined,
                  size: 30,
                  color: AppColors.primary,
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
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  store.address,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 9.5,
                    color: Colors.white.withValues(alpha: 0.8),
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
                    color: AppColors.primary,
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
      color: const Color(0xFFF7F3F5),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Expanded(child: _meta('تاريخ الإصدار', _date(quote.createdAt))),
          Expanded(child: _meta('ساري حتى', _date(quote.validUntil))),
          Expanded(
            child: _meta(
              'الحالة',
              quote.isExpired ? 'منتهي الصلاحية' : 'ساري',
              valueColor: quote.isExpired ? const Color(0xFFD32F2F) : const Color(0xFF2E9E63),
            ),
          ),
          Expanded(child: _meta('هاتف المحل', _ar(store.shopPhone))),
        ],
      ),
    );
  }

  Widget _meta(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 9,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Expanded(flex: 4, child: Text('الصنف', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
                Expanded(flex: 2, child: Text('الكمية', textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
                Expanded(flex: 2, child: Text('السعر', textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
                Expanded(flex: 2, child: Text('الإجمالي', textAlign: TextAlign.end, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < quote.items.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: i.isEven ? const Color(0xFFFBF8FA) : Colors.white,
                border: Border(bottom: BorderSide(color: AppColors.divider.withValues(alpha: 0.6))),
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
                          style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        if (quote.items[i].unit.isNotEmpty)
                          Text(
                            quote.items[i].unit,
                            style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 9, color: AppColors.textSecondary),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _ar('${quote.items[i].quantity}'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _money(quote.items[i].price),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _money(quote.items[i].lineTotal),
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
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
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          width: 250,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F3F5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            children: [
              _totalRow('المجموع', _money(quote.subtotal), false),
              if (quote.discountPercent > 0) ...[
                const SizedBox(height: 6),
                _totalRow('الخصم (${_ar(quote.discountPercent.toStringAsFixed(0))}٪)', '-${_money(quote.discountAmount)}', false),
              ],
              const SizedBox(height: 8),
              Container(height: 1, color: AppColors.divider),
              const SizedBox(height: 8),
              _totalRow('الإجمالي النهائي', '${_money(quote.total)} ${AppConstants.currency}', true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _totalRow(String label, String value, bool strong) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: strong ? 13 : 11,
            fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            color: strong ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: strong ? 15 : 11,
            fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            color: strong ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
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
              style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10.5, color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 8),
          ],
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Text(
              'هذا عرض سعر وليس فاتورة ضريبية — الأسعار سارية حتى تاريخ الانتهاء المذكور أعلاه.',
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 9.5, color: AppColors.primary.withValues(alpha: 0.9), height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}