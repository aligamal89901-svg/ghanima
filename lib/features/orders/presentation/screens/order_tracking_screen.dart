import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../chat/presentation/screens/chat_screen.dart';
import '../../orders_controller.dart';
import '../../data/models/order_model.dart';
import '../../../../core/utils/format.dart';

class OrderTrackingScreen extends StatefulWidget {
  final OrderModel order;
  final OrdersController orders;

  const OrderTrackingScreen({
    super.key,
    required this.order,
    required this.orders,
  });

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  Timer? _pollTimer;
  Timer? _chatTimer;

  String? _deliveryId;
  bool _chatEnabled = false;
  bool _sessionEnded = false;
  String? _driverName;
  String? _driverPhoto;
  bool _loadingChat = false;

  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _invoice;
  bool _itemsLoading = true;
  StreamSubscription? _itemsSub;
  StreamSubscription? _invoiceSub;

  static const List<OrderStatus> _steps = [
    OrderStatus.received,
    OrderStatus.reviewing,
    OrderStatus.preparing,
    OrderStatus.ready,
    OrderStatus.completed,
  ];

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted) setState(() {});
    });
    _loadItems();
    _loadInvoice();
    if (widget.order.driverId != null && widget.order.driverId!.isNotEmpty) {
      _loadDeliveryInfo();
      _chatTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (mounted && _deliveryId != null) _refreshDelivery();
      });
    }
  }

  Future<void> _loadItems() async {
    final c = SupabaseService.client;
    try {
      final rows = await c
          .from('order_items')
          .select()
          .eq('order_id', widget.order.id)
          .order('created_at');
      if (mounted)
        setState(() {
          _items = List<Map<String, dynamic>>.from(rows);
          _itemsLoading = false;
        });
      _itemsSub = c
          .from('order_items')
          .stream(primaryKey: ['id'])
          .eq('order_id', widget.order.id)
          .listen((rows) {
            if (!mounted) return;
            setState(() => _items = List<Map<String, dynamic>>.from(rows));
          });
    } catch (e) {
      if (mounted) setState(() => _itemsLoading = false);
    }
  }

  Future<void> _loadInvoice() async {
    final c = SupabaseService.client;
    try {
      final row = await c
          .from('invoices')
          .select()
          .eq('order_id', widget.order.id)
          .maybeSingle();
      if (row == null) {
        final ord = await c
            .from('orders')
            .select('status,customer_name,customer_device_id,total')
            .eq('id', widget.order.id)
            .maybeSingle();
        if (ord != null && ord['status'] == 'completed') {
          final items = await c
              .from('order_items')
              .select()
              .eq('order_id', widget.order.id);
          double total = 0;
          final invItems = <Map<String, dynamic>>[];
          for (final x in (items as List)) {
            final m = Map<String, dynamic>.from(x as Map);
            final q = ((m['available_qty'] ?? m['quantity']) as num).toInt();
            final price = (m['product_price'] as num).toDouble();
            total += price * q;
            if (q > 0)
              invItems.add({
                'name': m['product_name'],
                'qty': q,
                'line_total': price * q,
              });
          }
          final now = DateTime.now();
          await c.from('invoices').upsert({
            'id': 'INV-${widget.order.id}',
            'order_id': widget.order.id,
            'device_id': ord['customer_device_id'],
            'payment_method': 'cash',
            'payload': {
              'store_name': AppConstants.storeName,
              'date':
                  '${now.year}/${now.month}/${now.day} ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
              'customer': ord['customer_name'] ?? '',
              'items': invItems,
              'total': total,
            },
          });
          final created = await c
              .from('invoices')
              .select()
              .eq('order_id', widget.order.id)
              .maybeSingle();
          if (mounted)
            setState(
              () => _invoice = created == null
                  ? null
                  : Map<String, dynamic>.from(created),
            );
        } else {
          if (mounted) setState(() => _invoice = null);
        }
      } else {
        if (mounted) setState(() => _invoice = Map<String, dynamic>.from(row));
      }
      _invoiceSub = c
          .from('invoices')
          .stream(primaryKey: ['id'])
          .eq('order_id', widget.order.id)
          .listen((rows) {
            if (!mounted) return;
            if (rows.isNotEmpty)
              setState(() => _invoice = Map<String, dynamic>.from(rows.first));
          });
    } catch (_) {}
  }

  Future<void> _loadDeliveryInfo() async {
    setState(() => _loadingChat = true);
    try {
      final driverRow = await SupabaseService.fetchDriverById(
        widget.order.driverId!,
      );
      if (!mounted) return;
      setState(() {
        _driverName = driverRow?['name'] as String?;
        _driverPhoto = driverRow?['photo_url'] as String?;
      });
      await _refreshDelivery();
    } catch (e) {
      debugPrint('Load delivery info error: $e');
    } finally {
      if (mounted) setState(() => _loadingChat = false);
    }
  }

  Future<void> _refreshDelivery() async {
    try {
      final row = await SupabaseService.fetchDeliveryByOrder(widget.order.id);
      if (!mounted) return;
      if (row != null) {
        setState(() {
          _deliveryId = row['id'] as String;
          _chatEnabled = (row['chat_enabled'] as bool?) ?? false;
          final status = row['status'] as String?;
          _sessionEnded = status == 'delivered' || status == 'cancelled';
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _chatTimer?.cancel();
    _itemsSub?.cancel();
    _invoiceSub?.cancel();
    super.dispose();
  }

  IconData _stepIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.received:
        return Icons.check_circle_outline;
      case OrderStatus.reviewing:
        return Icons.rate_review_outlined;
      case OrderStatus.preparing:
        return Icons.inventory_2_outlined;
      case OrderStatus.ready:
        return Icons.store_outlined;
      case OrderStatus.completed:
        return Icons.flag_outlined;
      case OrderStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }

  void _openChat() {
    final deliveryId = _deliveryId;
    if (deliveryId == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          deliveryId: deliveryId,
          meType: 'customer',
          meName: widget.order.customerName,
        ),
      ),
    );
  }

  void _goHome() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showCancelSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
            Text(
              'إلغاء الطلب',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'هل تريد إلغاء الطلب ${widget.order.id}؟ لا يمكن التراجع عن الإلغاء.',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.of(sheetContext).pop(),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.divider),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'تراجع',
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
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      widget.orders.cancelOrder(widget.order.id);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: const Color(0xFFD32F2F),
                            margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            duration: const Duration(milliseconds: 1500),
                            content: const Text(
                              'تم إلغاء الطلب',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                    },
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD32F2F),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'تأكيد الإلغاء',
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentOrder = widget.orders.orders.firstWhere(
      (o) => o.id == widget.order.id,
      orElse: () => widget.order,
    );

    final isCancelled = currentOrder.status == OrderStatus.cancelled;
    final currentIndex = isCancelled ? -1 : _steps.indexOf(currentOrder.status);
    final isDelivery =
        currentOrder.driverId != null && currentOrder.driverId!.isNotEmpty;
    final isCompleted = currentOrder.status == OrderStatus.completed;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
              child: Row(
                children: [
                  BackButton(tooltip: 'رجوع', color: AppColors.primary, onPressed: _goHome),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'تتبع الطلب',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (isCompleted)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E9E63).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFF2E9E63).withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Text(
                        'مكتمل',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2E9E63),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _buildScooterHero(),
                  const SizedBox(height: 14),
                  _buildHeaderCard(currentOrder),
                  const SizedBox(height: 12),
                  _buildInvoiceCard(isCompleted),
                  const SizedBox(height: 12),
                  _buildPickupCard(currentOrder),
                  if (isDelivery) ...[
                    const SizedBox(height: 12),
                    _buildDriverCard(),
                    const SizedBox(height: 12),
                    _buildChatButton(),
                  ],
                  const SizedBox(height: 20),
                  if (isCancelled) _buildCancelledBanner(),
                  if (isCancelled) const SizedBox(height: 16),
                  _buildTimeline(currentIndex),
                  if (currentOrder.cancellable) ...[
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: () => _showCancelSheet(context),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFD32F2F)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'إلغاء الطلب',
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFD32F2F),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScooterHero() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFCC80)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Lottie.asset(
        'assets/animations/delivery_scooter_route.json',
        width: double.infinity,
        height: 200,
        fit: BoxFit.contain,
        repeat: true,
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(
            Icons.delivery_dining,
            size: 88,
            color: Color(0xFFF57C00),
          ),
        ),
      ),
    );
  }

  Widget _buildInvoiceCard(bool isCompleted) {
    if (_itemsLoading) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    final hasChanges = _items.any(
      (it) => it['item_status'] != null && it['item_status'] != 'pending',
    );
    double liveTotal = 0;
    for (final it in _items) {
      final price = (it['product_price'] as num?)?.toDouble() ?? 0;
      final avail =
          (it['available_qty'] as num?)?.toInt() ??
          (it['quantity'] as num? ?? 0).toInt();
      liveTotal += price * avail;
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasChanges ? AppColors.primary : AppColors.divider,
          width: hasChanges ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCompleted
                          ? 'الفاتورة النهائية'
                          : 'فاتورة الطلب الأولية',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (hasChanges && !isCompleted)
                      const Text(
                        'تم تحديث الكميات من المجهز',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 10.5,
                          color: Color(0xFF2E9E63),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              if (isCompleted && _invoice != null)
                const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF2E9E63),
                  size: 22,
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final it in _items) _invoiceRow(it),
          const Divider(height: 20),
          Row(
            children: [
              Text(
                'الإجمالي',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${liveTotal.toMoney()} ${AppConstants.currency}',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (hasChanges && !isCompleted)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الفاتورة النهائية ستظهر تلقائياً عند اكتمال التجهيز.',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _invoiceRow(Map<String, dynamic> it) {
    final name = (it['product_name'] ?? 'صنف') as String;
    final price = (it['product_price'] as num?)?.toDouble() ?? 0;
    final original = (it['quantity'] as num? ?? 0).toInt();
    final avail = (it['available_qty'] as num?)?.toInt() ?? original;
    final status = (it['item_status'] ?? 'pending') as String;
    Color badgeColor;
    String badgeText;
    switch (status) {
      case 'available':
        badgeColor = const Color(0xFF2E9E63);
        badgeText = 'متوفر';
        break;
      case 'partial':
        badgeColor = AppColors.primary;
        badgeText = 'جزئي';
        break;
      case 'missing':
        badgeColor = const Color(0xFFD32F2F);
        badgeText = 'غير متوفر';
        break;
      default:
        badgeColor = AppColors.textSecondary;
        badgeText = 'قيد التجهيز';
    }
    final lineTotal = price * avail;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      status == 'missing'
                          ? 'طلب: $original'
                          : (avail == original
                                ? '×$original'
                                : 'طلب: $original ← جهّز: $avail'),
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '${lineTotal.toMoney()} ر.ي',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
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
            child: _driverPhoto != null && _driverPhoto!.isNotEmpty
                ? ClipOval(
                    child: Image.network(
                      _driverPhoto!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.person_outline,
                        color: AppColors.primary,
                        size: 26,
                      ),
                    ),
                  )
                : Icon(
                    Icons.person_outline,
                    color: AppColors.primary,
                    size: 26,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'المندوب المسؤول',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _loadingChat ? '...' : (_driverName ?? 'المندوب'),
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Lottie.asset(
              'assets/animations/delivery_scooter_route.json',
              width: 96,
              height: 68,
              repeat: true,
              fit: BoxFit.contain,
              errorBuilder: (c, e, s) => Icon(
                Icons.delivery_dining_outlined,
                color: AppColors.primary,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatButton() {
    if (_loadingChat) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (_deliveryId == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'سيتم تفعيل المحادثة مع المندوب قريبًا.',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_sessionEnded) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF6B7280).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF6B7280).withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_outline, size: 18, color: Color(0xFF6B7280)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'انتهت جلسة هذه المحادثة بعد التسليم.',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!_chatEnabled) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.secondary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.hourglass_bottom, size: 18, color: AppColors.secondary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'تُفتح المحادثة مع ${_driverName ?? 'المندوب'} تلقائيًا عند تجهيز الطلب.',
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

    return GestureDetector(
      onTap: _openChat,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.chat_bubble_outline,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'محادثة ${_driverName ?? 'المندوب'}',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'الطلب جاهز للتسليم · اضغط للمحادثة',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_back, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'رقم الطلب',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  order.id,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${order.total.toMoney()} ${AppConstants.currency}',
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${order.itemCount} صنف',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPickupCard(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.schedule, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                'فترة الاستلام: ${order.pickupLabel}',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          if (order.note != null && order.note!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'ملاحظتك: ${order.note}',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCancelledBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFD32F2F).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFD32F2F).withValues(alpha: 0.4),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.cancel_outlined, size: 20, color: Color(0xFFD32F2F)),
          SizedBox(width: 8),
          Text(
            'تم إلغاء هذا الطلب',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFFD32F2F),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline(int currentIndex) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          for (int i = 0; i < _steps.length; i++) ...[
            _buildStep(_steps[i], i, currentIndex),
            if (i < _steps.length - 1)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 16),
                child: SizedBox(
                  height: 24,
                  child: Container(
                    width: 2,
                    color: i < currentIndex
                        ? AppColors.primary
                        : AppColors.divider,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildStep(OrderStatus status, int index, int currentIndex) {
    final isDone = currentIndex >= 0 && index < currentIndex;
    final isCurrent = index == currentIndex;
    final isActive = isDone || isCurrent;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : AppColors.background,
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? Colors.transparent : AppColors.divider,
            ),
          ),
          child: Icon(
            isDone ? Icons.check : _stepIcon(status),
            size: 18,
            color: isActive ? Colors.white : AppColors.divider,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                orderStatusLabel(status),
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
              if (isCurrent)
                Text(
                  'طلبك الآن هنا',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
