import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import '../../../../core/services/payment_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/services/child_lock.dart';
import '../../../../core/services/session_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/utils/store_hours.dart';
import '../../../cart/cart_controller.dart';
import '../../../drivers/data/models/driver_model.dart';
import '../../../drivers/drivers_controller.dart';
import '../../../orders/orders_controller.dart';
import 'order_success_screen.dart';
import '../../../../core/services/push_service.dart';

class CheckoutScreen extends StatefulWidget {
  final CartController cart;
  final OrdersController orders;
  final DriversController drivers;
  final VoidCallback? onBackToHome;

  CheckoutScreen({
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
  final TextEditingController _manualAddressController = TextEditingController();

  late final bool _isOpen;
  late PickupShift _selectedShift;
  String? _errorText;
  String? _driverErrorText;

  bool _isDelivery = false;
  Driver? _selectedDriver;

  double? _latitude;
  double? _longitude;
  bool _isFetchingLocation = false; const String _payCurrency = 'YER'; List<Map<String, dynamic>> _payMethods = []; Map<String, dynamic>? _payMethod; Uint8List? _receiptBytes; String? _receiptName; 

  @override
  void initState() {
    super.initState(); PaymentService.fetchMethods().then((m){ if(mounted) setState(()=>_payMethods=m); });
    final now = DateTime.now();
    final current = StoreHours.currentShift(now);
    _isOpen = current != null;
    _selectedShift = current ?? StoreHours.nextShift(now);
    _nameController.text = SessionService.savedCustomerName ?? '';
    _phoneController.text = SessionService.savedCustomerPhone ?? '';
    _loadSavedAddress();
    widget.drivers.refresh();
  }

  Future<void> _loadSavedAddress() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('saved_address_enabled') ?? false;
    final address = prefs.getString('saved_address') ?? '';
    if (enabled && address.isNotEmpty && mounted) {
      setState(() => _addressController.text = address);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    _addressController.dispose();
    _manualAddressController.dispose();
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
          timeLimit: Duration(seconds: 10),
        );
        setState(() {
          _latitude = position.latitude;
          _longitude = position.longitude;
          _isFetchingLocation = false;
          _errorText = null;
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

  /// عنوان التوصيل النهائي: العنوان المكتوب يدوياً + أي تفاصيل إضافية.
  String get _deliveryAddressText {
    final manual = _manualAddressController.text.trim();
    final details = _addressController.text.trim();
    if (manual.isEmpty) return details;
    if (details.isEmpty || details == manual) return manual;
    return '$manual — $details';
  }

  bool get _hasManualAddress => _manualAddressController.text.trim().length >= 8;
  bool get _locationReady => _latitude != null || _hasManualAddress;

  Future<void> _review() async {
    // الطلب يحتاج حساباً حقيقياً — الزائر يكمّل تصفحه وسلته محفوظة.
    if (!await SignInGate.require(context, 'إتمام الطلب')) return;
    // قفل الأطفال لحظة الضغط — قبل أي تحقق
    if (!await ChildLock.guard()) {
      return;
    }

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
        setState(() => _errorText = 'مبلغ الطلب أقل من الحد الأدنى للمندوب المختار (${_selectedDriver!.minOrder.toStringAsFixed(0)} ريال).');
        return;
      }
      if (_latitude == null || _longitude == null) {
        if (!_hasManualAddress) {
          setState(() => _errorText = 'حدد موقعك بزر «موقعي الحالي» أو اكتب عنوانك يدوياً (الحي والشارع).');
          return;
        }
      }
    }

    setState(() => _errorText = null);
    _showConfirmSheet(name, digits);
  }

  void _showConfirmSheet(String name, String digits) {
    final note = _noteController.text.trim();
    final address = _deliveryAddressText;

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

  Future<void> _placeOrder(String name, String digits, String note, String address) async {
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
      driverId: _isDelivery ? _selectedDriver?.id : null, paymentMethodId: _payMethod?['id']?.toString(), paymentCurrency: _payCurrency, receiptUrl: _receiptBytes == null ? null : await PaymentService.uploadReceipt(_receiptBytes!, _receiptName ?? 'receipt'), receiptName: _receiptName,
    );
    PushService.attachCustomerDevice(order.id);
    widget.cart.clear();
    if (!mounted) return; Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (ctx) => OrderSuccessScreen(
          order: order,
          orders: widget.orders,
          onBackToHome: widget.onBackToHome ?? () => Navigator.of(ctx).popUntil((route) => route.isFirst),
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
          padding: EdgeInsets.fromLTRB(16, 8, 16, 120),
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(0, 8, 8, 8),
              child: Row(
                children: [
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
            SizedBox(height: 8),
            _buildStatusBanner(),
            SizedBox(height: 16),
            _sectionTitle('طريقة الاستلام', Icons.swap_horiz),
            SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _methodTile(
                    isDelivery: false,
                    icon: Icons.storefront_outlined,
                    title: 'استلام من المتجر',
                    subtitle: 'استلم طلبك مباشرة من المحل',
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _methodTile(
                    isDelivery: true,
                    icon: Icons.delivery_dining_outlined,
                    title: 'توصيل للموقع',
                    subtitle: 'يوصلك المندوب إلى موقعك',
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            if (_isDelivery) ...[
              _sectionTitle('اختر المندوب', Icons.person_pin),
              SizedBox(height: 10),
              ListenableBuilder(
                listenable: widget.drivers,
                builder: (context, child) {
                  final activeDrivers = widget.drivers.items.where((d) => d.isActive).toList();
                  if (activeDrivers.isEmpty) {
                    return Container(
                      padding: EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 18, color: AppColors.textSecondary),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'لا يوجد مندوبين متاحين حالياً.',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: activeDrivers.map((driver) => _driverTile(driver)).toList(),
                  );
                },
              ),
              if (_driverErrorText != null) ...[
                SizedBox(height: 8),
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Color(0xFFD32F2F).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Color(0xFFD32F2F).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, size: 16, color: Color(0xFFD32F2F)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _driverErrorText!,
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFD32F2F),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 16),
              _buildLocationCard(),
              SizedBox(height: 12),
              _field(_addressController, 'تفاصيل إضافية للعنوان (مثال: بجوار المسجد)', lines: 2),
              SizedBox(height: 12),
              _field(_noteController, 'ملاحظة اختيارية للمندوب', lines: 2),
            ],
            
              _sectionTitle('طريقة الدفع', Icons.payments_outlined),
              const SizedBox(height: 8),
              ..._payMethods.where((m)=>m['currency']==_payCurrency).map((m)=>RadioListTile<Map<String,dynamic>>(value:m, groupValue:_payMethod, onChanged:(v)=>setState(()=>_payMethod=v), title:Text('${m['bank_name'] ?? ''} - ${m['account_name'] ?? ''}'), subtitle:Text('${m['account_number'] ?? ''} ${m['instructions'] ?? ''}'))),
              if (_payMethods.where((m)=>m['currency']==_payCurrency).isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('الدفع عند الاستلام/التوصيل متاح')),
              if (_payMethod != null) OutlinedButton.icon(onPressed: () async { final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf','jpg','jpeg','png','webp']); if (r.isNotEmpty) { final b = await r.single.readAsBytes(); setState((){ _receiptBytes = b; _receiptName = r.single.name; }); } }, icon: const Icon(Icons.attach_file), label: Text(_receiptName ?? 'إرفاق سند التحويل (PDF/صورة)')),
              const SizedBox(height: 16),
              if (!_isDelivery) ...[ _sectionTitle('فترة الاستلام', Icons.schedule),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _shiftTile(PickupShift.morning)),
                  SizedBox(width: 10),
                  Expanded(child: _shiftTile(PickupShift.evening)),
                ],
              ),
              SizedBox(height: 16),
              _field(_nameController, 'اسم العميل الثلاثي'),
              SizedBox(height: 12),
              _field(_phoneController, 'رقم الجوال', keyboard: TextInputType.phone),
              SizedBox(height: 12),
              _field(_noteController, 'ملاحظة اختيارية (مثال: الاتصال قبل الوصول)', lines: 2),
            ],
            if (_isDelivery) ...[
              SizedBox(height: 4),
              _field(_nameController, 'اسم العميل الثلاثي'),
              SizedBox(height: 12),
              _field(_phoneController, 'رقم الجوال', keyboard: TextInputType.phone),
            ],
            if (_errorText != null) ...[
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Color(0xFFD32F2F).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Color(0xFFD32F2F).withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, size: 16, color: Color(0xFFD32F2F)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorText!,
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD32F2F),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // سبب المنع يظهر عند الزر نفسه، ما يضيع فوق في أعلى النموذج.
            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, size: 16, color: Color(0xFFD32F2F)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _errorText!,
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFD32F2F),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            GestureDetector(
          onTap: _review,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              'مراجعة الطلب • ${AppConstants.formatMoney(_finalTotal)}',
              style: TextStyle(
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

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
        SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _methodTile({
    required bool isDelivery,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _isDelivery == isDelivery;
    return GestureDetector(
      onTap: () {
        setState(() {
          _isDelivery = isDelivery;
          if (!isDelivery) {
            _selectedDriver = null;
            _driverErrorText = null;
          }
          _errorText = null;
        });
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                          )
                        : null,
                    color: isSelected ? null : AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 22,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
                if (isSelected)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Color(0xFF2E9E63),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.check, size: 12, color: Colors.white),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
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
          setState(() => _driverErrorText = 'الحد الأدنى لطلب هذا المندوب ${driver.minOrder.toStringAsFixed(0)} ريال، ومبلغ طلبك الحالي ${widget.cart.totalPrice.toStringAsFixed(0)} ريال.');
          return;
        }
        setState(() {
          _selectedDriver = driver;
          _driverErrorText = null;
          _errorText = null;
        });
      },
      child: Opacity(
        opacity: isSelectable || isSelected ? 1 : 0.6,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 220),
          margin: EdgeInsets.only(bottom: 10),
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.divider,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.background,
                  border: Border.all(color: AppColors.divider),
                ),
                child: driver.photoUrl != null && driver.photoUrl!.isNotEmpty
                    ? ClipOval(
                        child: Image.network(
                          driver.photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(Icons.person_outline, color: AppColors.primary, size: 26),
                        ),
                      )
                    : Icon(Icons.person_outline, color: AppColors.primary, size: 26),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      driver.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        _badge(
                          icon: driver.vehicleType == 'car' ? Icons.directions_car : Icons.two_wheeler,
                          label: driver.vehicleType == 'car' ? 'سيارة' : 'دراجة',
                        ),
                        SizedBox(width: 6),
                        _badge(icon: Icons.schedule, label: '${driver.avgTimeMinutes} دقيقة'),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          isSelectable ? Icons.check_circle_outline : Icons.lock_outline,
                          size: 13,
                          color: isSelectable ? Color(0xFF2E9E63) : Color(0xFFD32F2F),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'أدنى طلب ${driver.minOrder.toStringAsFixed(0)} ريال',
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isSelectable ? AppColors.textSecondary : Color(0xFFD32F2F),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    driver.deliveryFee.toStringAsFixed(0),
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    'رسوم التوصيل',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 6),
                  Icon(
                    isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: isSelected ? AppColors.primary : AppColors.divider,
                    size: 22,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge({required IconData icon, required String label}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _locationReady ? Color(0xFF2E9E63) : AppColors.divider,
          width: _locationReady ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: (_locationReady ? Color(0xFF2E9E63) : AppColors.primary).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  color: _locationReady ? Color(0xFF2E9E63) : AppColors.primary,
                  size: 18,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  _locationReady
                      ? (_latitude != null ? 'تم تحديد الموقع بنجاح' : 'عنوان التوصيل مكتوب')
                      : 'موقع التوصيل',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _locationReady ? Color(0xFF2E9E63) : AppColors.textPrimary,
                  ),
                ),
              ),
              if (_isFetchingLocation)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isFetchingLocation ? null : _getCurrentLocation,
                  icon: Icon(Icons.my_location, size: 18),
                  label: Text(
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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (_latitude != null) ...[
                SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openInMaps,
                    icon: Icon(Icons.map_outlined, size: 18),
                    label: Text(
                      'عرض بالخريطة',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (_latitude != null) ...[
            SizedBox(height: 8),
            Text(
              'الإحداثيات: ${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Divider(color: AppColors.divider)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'أو اكتب عنوانك يدوياً',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(child: Divider(color: AppColors.divider)),
            ],
          ),
          SizedBox(height: 10),
          TextField(
            controller: _manualAddressController,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: 'الحي، الشارع، أقرب معلم',
              hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
              prefixIcon: Icon(Icons.edit_location_alt_outlined, size: 20, color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: AppColors.divider)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: AppColors.primary)),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'لو ما قدرت تحدد موقعك، اكتب عنوانك هنا ونوصلك عليه.',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner() {
    if (_isOpen) {
      return Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Color(0xFF2E9E63).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Color(0xFF2E9E63).withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.store_outlined, size: 18, color: Color(0xFF2E9E63)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'المحل مفتوح الآن.',
                style: TextStyle(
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
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: AppColors.secondary),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'المحل مغلق حاليًا.',
              style: TextStyle(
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
            SizedBox(height: 2),
            Text(
              StoreHours.shiftHoursLabel(shift),
              style: TextStyle(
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
        hintStyle: TextStyle(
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
          borderSide: BorderSide(color: AppColors.primary),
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
      decoration: BoxDecoration(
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
          SizedBox(height: 20),
          Text(
            'مراجعة الطلب',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 16),
          Container(
            padding: EdgeInsets.all(14),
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
                  _row('موقع التوصيل', 'تم تحديده عبر GPS', color: Color(0xFF2E9E63)),
                ],
                if (customAddress != null) ...[
                  _divider(),
                  _row(hasLocation ? 'تفاصيل العنوان' : 'عنوان التوصيل', customAddress!),
                ],
                if (note != null) ...[
                  _divider(),
                  _row('ملاحظة', note!),
                ],
                if (deliveryFee > 0) ...[
                  _divider(),
                  _row('رسوم التوصيل', '+ ${deliveryFee.toStringAsFixed(2)} ريال', color: AppColors.primary),
                ],
                _divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'الإجمالي النهائي',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      AppConstants.formatMoney(finalTotal),
                      style: TextStyle(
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
          SizedBox(height: 20),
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
                    child: Text(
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
              SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: onConfirm,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(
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
    return Padding(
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
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        Flexible(
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: 12),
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
