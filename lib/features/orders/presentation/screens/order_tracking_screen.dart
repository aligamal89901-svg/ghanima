import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../chat/presentation/screens/chat_screen.dart';
import '../../orders_controller.dart';
import '../../data/models/order_model.dart';

class OrderTrackingScreen extends StatefulWidget {
  final OrderModel order;
  final OrdersController orders;

  OrderTrackingScreen({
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

  static List<OrderStatus> _steps = [
    OrderStatus.received,
    OrderStatus.reviewing,
    OrderStatus.preparing,
    OrderStatus.ready,
    OrderStatus.completed,
  ];

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(Duration(seconds: 2), (_) {
      if (mounted) setState(() {});
    });
    if (widget.order.driverId != null && widget.order.driverId!.isNotEmpty) {
      _loadDeliveryInfo();
      _chatTimer = Timer.periodic(Duration(seconds: 5), (_) {
        if (mounted && _deliveryId != null) _refreshDelivery();
      });
    }
  }

  Future<void> _loadDeliveryInfo() async {
    setState(() => _loadingChat = true);
    try {
      final driverRow = await SupabaseService.fetchDriverById(widget.order.driverId!);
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

  void _showCancelSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 28),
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
              'إلغاء الطلب',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'هل تريد إلغاء الطلب ${widget.order.id}؟ لا يمكن التراجع عن الإلغاء.',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
            SizedBox(height: 20),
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
                SizedBox(width: 10),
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
                            backgroundColor: Color(0xFFD32F2F),
                            margin: EdgeInsets.fromLTRB(20, 0, 20, 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(Radius.circular(12)),
                            ),
                            duration: Duration(milliseconds: 1500),
                            content: Text(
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
                        color: Color(0xFFD32F2F),
                        borderRadius: BorderRadius.all(Radius.circular(14)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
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
    final isDelivery = currentOrder.driverId != null && currentOrder.driverId!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
              child: Row(
                children: [
                  BackButton(color: AppColors.primary),
                  SizedBox(width: 4),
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
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _buildHeaderCard(currentOrder),
                  SizedBox(height: 12),
                  _buildPickupCard(currentOrder),
                  if (isDelivery) ...[
                    SizedBox(height: 12),
                    _buildDriverCard(),
                    SizedBox(height: 12),
                    _buildChatButton(),
                  ],
                  SizedBox(height: 20),
                  if (isCancelled) _buildCancelledBanner(),
                  if (isCancelled) SizedBox(height: 16),
                  _buildTimeline(currentIndex),
                  if (currentOrder.cancellable) ...[
                    SizedBox(height: 24),
                    GestureDetector(
                      onTap: () => _showCancelSheet(context),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          border: Border.all(color: Color(0xFFD32F2F)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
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

  Widget _buildDriverCard() {
    return Container(
      padding: EdgeInsets.all(14),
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
                  'المندوب المسؤول',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 2),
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
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.delivery_dining_outlined, color: AppColors.primary, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildChatButton() {
    if (_loadingChat) {
      return Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Center(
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
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Color(0xFF6B7280).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Color(0xFF6B7280).withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.lock_outline, size: 18, color: Color(0xFF6B7280)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'انتهت جلسة هذه المحادثة بعد التسليم.',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6B7280),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!_chatEnabled) {
      return Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.secondary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.hourglass_bottom, size: 18, color: AppColors.secondary),
            SizedBox(width: 8),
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
        padding: EdgeInsets.all(14),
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
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.chat_bubble_outline, color: Colors.white, size: 18),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'محادثة ${_driverName ?? 'المندوب'}',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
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
            Icon(Icons.arrow_back, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(OrderModel order) {
    return Container(
      padding: EdgeInsets.all(18),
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
                SizedBox(height: 4),
                Text(
                  order.id,
                  style: TextStyle(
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
                '${order.total.toStringAsFixed(2)} ${AppConstants.currency}',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 4),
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
      padding: EdgeInsets.all(14),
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
              SizedBox(width: 8),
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
            SizedBox(height: 8),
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
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color(0xFFD32F2F).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Color(0xFFD32F2F).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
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
      padding: EdgeInsets.all(18),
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
                padding: EdgeInsetsDirectional.only(start: 16),
                child: SizedBox(
                  height: 24,
                  child: Container(
                    width: 2,
                    color: i < currentIndex ? AppColors.primary : AppColors.divider,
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
        SizedBox(width: 12),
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
                  color: isActive ? AppColors.textPrimary : AppColors.textSecondary,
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