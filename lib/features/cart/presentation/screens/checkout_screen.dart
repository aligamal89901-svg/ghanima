import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/services/session_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/store_hours.dart';
import '../../../orders/orders_controller.dart';
import '../../cart_controller.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final CartController cart;
  final OrdersController orders;
  final VoidCallback? onBackToHome;

  const CheckoutScreen({
    super.key,
    required this.cart,
    required this.orders,
    this.onBackToHome,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  late final bool _isOpen;
  late final bool _nextIsTomorrow;
  late PickupShift _selectedShift;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final current = StoreHours.currentShift(now);
    _isOpen = current != null;
    _selectedShift = current ?? StoreHours.nextShift(now);
    _nextIsTomorrow = !_isOpen && StoreHours.nextShiftIsTomorrow(now);
    _nameController.text = SessionService.savedCustomerName ?? '';
    _phoneController.text = SessionService.savedCustomerPhone ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _review() {
    final name = _nameController.text.trim();
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');

    if (name.isEmpty) {
      setState(() => _errorText = 'أدخل اسم العميل الثلاثي.');
      return;
    }
    if (digits.length < 9 || digits.length > 15) {
      setState(() => _errorText = 'أدخل رقم جوال صحيح (9–15 رقمًا).');
      return;
    }

    setState(() => _errorText = null);
    _showConfirmSheet(name, digits);
  }

  void _showConfirmSheet(String name, String digits) {
    final note = _noteController.text.trim();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _ConfirmSheet(
        totalCount: widget.cart.totalCount,
        totalPrice: widget.cart.totalPrice,
        customerName: name,
        customerPhone: digits,
        pickupLabel: pickupShiftLabel(_selectedShift),
        pickupHours: StoreHours.shiftHoursLabel(_selectedShift),
        note: note.isEmpty ? null : note,
        onCancel: () => Navigator.of(sheetContext).pop(),
        onConfirm: () {
          Navigator.of(sheetContext).pop();
          _placeOrder(name, digits, note);
        },
      ),
    );
  }

  void _placeOrder(String name, String digits, String note) {
    SessionService.savedCustomerName = name;
    SessionService.savedCustomerPhone = digits;

    final order = widget.orders.placeOrder(
      items: widget.cart.items,
      total: widget.cart.totalPrice,
      customerName: name,
      customerPhone: digits,
      pickupLabel: pickupShiftLabel(_selectedShift),
      note: note.isEmpty ? null : note,
    );
    widget.cart.clear();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => OrderSuccessScreen(
          order: order,
          orders: widget.orders,
          onBackToHome: widget.onBackToHome ??
              () => Navigator.of(context).popUntil((route) => route.isFirst),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(0, 8, 8, 8),
              child: Row(
                children: const [
                  BackButton(color: AppColors.primary),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'إتمام الطلب',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _buildStatusBanner(),
            const SizedBox(height: 16),
            const Text(
              'فترة الاستلام',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _shiftTile(PickupShift.morning),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _shiftTile(PickupShift.evening),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _field(_nameController, 'اسم العميل الثلاثي'),
            const SizedBox(height: 12),
            _field(_phoneController, 'رقم الجوال', keyboard: TextInputType.phone),
            const SizedBox(height: 12),
            _field(_noteController, 'ملاحظة اختيارية (مثال: الاتصال قبل الوصول)',
                lines: 2),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFD32F2F),
                ),
              ),
            ],
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _review,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  'مراجعة الطلب • ${widget.cart.totalPrice.toStringAsFixed(2)} ${AppConstants.currency}',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBanner() {
    if (_isOpen) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF2E9E63).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF2E9E63).withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.store_outlined, size: 18, color: Color(0xFF2E9E63)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'المحل مفتوح الآن — فترة الاستلام المحددة: ${pickupShiftLabel(_selectedShift)}.',
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2E9E63),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.secondary.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.secondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'المحل مغلق حاليًا — سيتم الاستلام في الفترة ال${pickupShiftLabel(_selectedShift)}${_nextIsTomorrow ? ' (غدًا)' : ''}.',
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shiftTile(PickupShift shift) {
    final isSelected = _selectedShift == shift;
    return GestureDetector(
      onTap: () => setState(() => _selectedShift = shift),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              pickupShiftLabel(shift),
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              StoreHours.shiftHoursLabel(shift),
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint, {
    TextInputType? keyboard,
    int lines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: lines,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          color: AppColors.textSecondary,
        ),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}

class _ConfirmSheet extends StatelessWidget {
  final int totalCount;
  final double totalPrice;
  final String customerName;
  final String customerPhone;
  final String pickupLabel;
  final String pickupHours;
  final String? note;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _ConfirmSheet({
    required this.totalCount,
    required this.totalPrice,
    required this.customerName,
    required this.customerPhone,
    required this.pickupLabel,
    required this.pickupHours,
    this.note,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'مراجعة الطلب',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'تأكد من بياناتك قبل التأكيد النهائي.',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _row('عدد الأصناف', '$totalCount'),
                _divider(),
                _row('فترة الاستلام', '$pickupLabel ($pickupHours)'),
                _divider(),
                _row('اسم العميل', customerName),
                _divider(),
                _row('رقم الجوال', customerPhone, ltr: true),
                if (note != null) ...[
                  _divider(),
                  _row('ملاحظة', note!),
                ],
                _divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'الإجمالي',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${totalPrice.toStringAsFixed(2)} ${AppConstants.currency}',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onCancel,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.divider),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'إلغاء',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: onConfirm,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'تأكيد الطلب',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Divider(height: 1, color: AppColors.divider),
    );
  }

  Widget _row(String label, String value, {bool ltr = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: Text(
              value,
              textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}