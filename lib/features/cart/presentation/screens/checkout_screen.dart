import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/services/session_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/store_hours.dart';
import '../../../cart/cart_controller.dart';
import '../../../drivers/data/models/driver_model.dart';
import '../../../drivers/drivers_controller.dart';
import '../../../orders/orders_controller.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final CartController cart;
  final OrdersController orders;
  final DriversController drivers;
  final VoidCallback? onBackToHome;

  const CheckoutScreen({
    super.key,
    required this.cart,
    required this.orders,
    required this.drivers,
    this.onBackToHome,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  late final bool _isOpen;
  late PickupShift _selectedShift;
  String? _errorText;
  String? _driverErrorText;

  bool _isDelivery = false;
  Driver? _selectedDriver;

  double? _latitude;
  double? _longitude;
  bool _isFetchingLocation = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final current = StoreHours.currentShift(now);
    _isOpen = current != null;
    _selectedShift = current ?? StoreHours.nextShift(now);
    _nameController.text = SessionService.savedCustomerName ?? '';
    _phoneController.text = SessionService.savedCustomerPhone ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  double get _finalTotal {
    double total = widget.cart.totalPrice;
    if (_isDelivery && _selectedDriver != null) {
      total += _selectedDriver!.deliveryFee;
    }
    return total;
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isFetchingLocation = true);
    try {
      var status = await Permission.location.status;
      if (status.isDenied || status.isPermanentlyDenied) {
        status = await Permission.location.request();
      }
      if (status.isGranted) {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 10),
        );
        setState(() {
          _latitude = position.latitude;
          _longitude = position.longitude;
          _isFetchingLocation = false;
        });
      } else {
        setState(() {
          _errorText = 'يرجى السماح بالوصول إلى الموقع من إعدادات الجهاز.';
          _isFetchingLocation = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorText = 'تعذر تحديد الموقع. تأكد من تفعيل GPS.';
        _isFetchingLocation = false;
      });
    }
  }

  void _openInMaps() {
    if (_latitude != null && _longitude != null) {
      final url = 'https://www.google.com/maps?q=$_latitude,$_longitude';
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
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

    if (_isDelivery) {
      if (_selectedDriver == null) {
        setState(() => _errorText = 'يرجى اختيار مندوب للتوصيل.');
        return;
      }
      if (widget.cart.totalPrice < _selectedDriver!.minOrder) {
        setState(() => _errorText = 'مبلغ الطلب (${widget.cart.totalPrice} ر.ي) أقل من الحد الأدنى للمندوب المختار (${_selectedDriver!.minOrder} ر.ي).');
        return;
      }
    }

    setState(() => _errorText = null);
    _showConfirmSheet(name, digits);
  }

  void _showConfirmSheet(String name, String digits) {
    final note = _noteController.text.trim();
    final address = _addressController.text.trim();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _ConfirmSheet(
        totalCount: widget.cart.totalCount,
        cartTotal: widget.cart.totalPrice,
        deliveryFee: _isDelivery ? (_selectedDriver?.deliveryFee ?? 0) : 0,
        finalTotal: _finalTotal,
        customerName: name,
        customerPhone: digits,
        pickupLabel: _isDelivery ? 'توصيل للموقع' : pickupShiftLabel(_selectedShift),
        pickupHours: _isDelivery
            ? (_selectedDriver != null ? 'خلال ${_selectedDriver!.avgTimeMinutes} دقيقة تقريباً' : '')
            : StoreHours.shiftHoursLabel(_selectedShift),
        driverName: _isDelivery ? _selectedDriver?.name : null,
        note: note.isEmpty ? null : note,
        customAddress: address.isEmpty ? null : address,
        hasLocation: _isDelivery ? (_latitude != null && _longitude != null) : false,
        onCancel: () => Navigator.of(sheetContext).pop(),
        onConfirm: () {
          Navigator.of(sheetContext).pop();
          _placeOrder(name, digits, note, address);
        },
      ),
    );
  }

  void _placeOrder(String name, String digits, String note, String address) {
    SessionService.savedCustomerName = name;
    SessionService.savedCustomerPhone = digits;

    final order = widget.orders.placeOrder(
      items: widget.cart.items,
      total: _finalTotal,
      customerName: name,
      customerPhone: digits,
      pickupLabel: _isDelivery ? 'توصيل' : pickupShiftLabel(_selectedShift),
      note: note.isEmpty ? null : note,
      latitude: _isDelivery ? _latitude : null,
      longitude: _isDelivery ? _longitude : null,
      customAddress: address.isEmpty ? null : address,
      driverId: _isDelivery ? _selectedDriver?.id : null,
    );
    widget.cart.clear();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => OrderSuccessScreen(
          order: order,
          orders: widget.orders,
          onBackToHome: widget.onBackToHome ?? () => Navigator.of(context).popUntil((route) => route.isFirst),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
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
              'طريقة الاستلام',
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
                Expanded(child: _methodTile(false, 'استلام من المتجر 🏪')),
                const SizedBox(width: 10),
                Expanded(child: _methodTile(true, 'توصيل للموقع 🚚')),
              ],
            ),
            const SizedBox(height: 16),
            if (_isDelivery) ...[
              const Text(
                'اختر المندوب',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ListenableBuilder(
                listenable: widget.drivers,
                builder: (context, child) {
                  final activeDrivers = widget.drivers.items.where((d) => d.isActive).toList();
                  if (activeDrivers.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'لا يوجد مندوبين متاحين حالياً.',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: activeDrivers.map((driver) => _driverTile(driver)).toList(),
                  );
                },
              ),
              if (_driverErrorText != null) ...[
                const SizedBox(height: 8),
                Text(
                  _driverErrorText!,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFD32F2F),
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
            if (!_isDelivery) ...[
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
                  Expanded(child: _shiftTile(PickupShift.morning)),
                  const SizedBox(width: 10),
                  Expanded(child: _shiftTile(PickupShift.evening)),
                ],
              ),
              const SizedBox(height: 16),
            ],
            _field(_nameController, 'اسم العميل الثلاثي'),
            const SizedBox(height: 12),
            _field(_phoneController, 'رقم الجوال', keyboard: TextInputType.phone),
            const SizedBox(height: 16),
            if (_isDelivery) ...[
              _buildLocationCard(),
              const SizedBox(height: 12),
              _field(_addressController, 'تفاصيل إضافية للعنوان (مثال: بجوار المسجد)', lines: 2),
            ],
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
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: GestureDetector(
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
              'مراجعة الطلب • ${_finalTotal.toStringAsFixed(2)} ${AppConstants.currency}',
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _methodTile(bool isDelivery, String label) {
    final isSelected = _isDelivery == isDelivery;
    return GestureDetector(
      onTap: () {
        setState(() {
          _isDelivery = isDelivery;
          if (!isDelivery) {
            _selectedDriver = null;
            _driverErrorText = null;
          }
        });
      },
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isSelected ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _driverTile(Driver driver) {
    final bool isSelectable = widget.cart.totalPrice >= driver.minOrder;
    final bool isSelected = _selectedDriver?.id == driver.id;

    return GestureDetector(
      onTap: () {
        if (!isSelectable) {
          setState(() => _driverErrorText = 'عذراً، الحد الأدنى لطلب هذا المندوب هو ${driver.minOrder} ر.ي');
          return;
        }
        setState(() {
          _selectedDriver = driver;
          _driverErrorText = null;
          _errorText = null;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isSelectable ? AppColors.divider : const Color(0xFFD32F2F).withValues(alpha: 0.3)),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    driver.name,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${driver.vehicleType == 'car' ? '🚗 سيارة' : '🏍️ دراجة'} • ${driver.avgTimeMinutes} دقيقة',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${driver.deliveryFee} ر.ي',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'أدنى طلب: ${driver.minOrder} ر.ي',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: isSelectable ? AppColors.textSecondary : const Color(0xFFD32F2F),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected ? Icons.check_circle : (isSelectable ? Icons.radio_button_unchecked : Icons.block),
              color: isSelected ? AppColors.primary : (isSelectable ? AppColors.divider : const Color(0xFFD32F2F)),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _latitude != null ? const Color(0xFF2E9E63) : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                color: _latitude != null ? const Color(0xFF2E9E63) : AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _latitude != null ? 'تم تحديد الموقع بنجاح' : 'موقع التوصيل',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _latitude != null ? const Color(0xFF2E9E63) : AppColors.textPrimary,
                  ),
                ),
              ),
              if (_isFetchingLocation)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isFetchingLocation ? null : _getCurrentLocation,
                  icon: const Icon(Icons.my_location, size: 18),
                  label: const Text(
                    'موقعي الحالي',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (_latitude != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openInMaps,
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text(
                      'عرض بالخريطة',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (_latitude != null) ...[
            const SizedBox(height: 8),
            Text(
              'الإحداثيات: ${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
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
          border: Border.all(color: const Color(0xFF2E9E63).withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            const Icon(Icons.store_outlined, size: 18, color: Color(0xFF2E9E63)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'المحل مفتوح الآن.',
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
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.secondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'المحل مغلق حاليًا.',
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
          color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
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
  final double cartTotal;
  final double deliveryFee;
  final double finalTotal;
  final String customerName;
  final String customerPhone;
  final String pickupLabel;
  final String pickupHours;
  final String? driverName;
  final String? note;
  final String? customAddress;
  final bool hasLocation;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _ConfirmSheet({
    required this.totalCount,
    required this.cartTotal,
    required this.deliveryFee,
    required this.finalTotal,
    required this.customerName,
    required this.customerPhone,
    required this.pickupLabel,
    required this.pickupHours,
    this.driverName,
    this.note,
    this.customAddress,
    required this.hasLocation,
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
                _row('طريقة الاستلام', pickupLabel),
                if (pickupHours.isNotEmpty) ...[
                  _divider(),
                  _row('الوقت المتوقع', pickupHours),
                ],
                if (driverName != null) ...[
                  _divider(),
                  _row('المندوب', driverName!),
                ],
                _divider(),
                _row('اسم العميل', customerName),
                _divider(),
                _row('رقم الجوال', customerPhone, ltr: true),
                if (hasLocation) ...[
                  _divider(),
                  _row('موقع التوصيل', 'تم تحديده عبر GPS ✓', color: const Color(0xFF2E9E63)),
                ],
                if (customAddress != null) ...[
                  _divider(),
                  _row('تفاصيل العنوان', customAddress!),
                ],
                if (note != null) ...[
                  _divider(),
                  _row('ملاحظة', note!),
                ],
                if (deliveryFee > 0) ...[
                  _divider(),
                  _row('رسوم التوصيل', '+ ${deliveryFee.toStringAsFixed(2)} ر.ي', color: AppColors.primary),
                ],
                _divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'الإجمالي النهائي',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${finalTotal.toStringAsFixed(2)} ${AppConstants.currency}',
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

  Widget _row(String label, String value, {bool ltr = false, Color? color}) {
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
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color ?? AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}