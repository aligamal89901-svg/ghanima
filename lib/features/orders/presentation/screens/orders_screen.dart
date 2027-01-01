import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_drawer_button.dart';
import '../../orders_controller.dart';
import '../../data/models/order_model.dart';
import 'order_tracking_screen.dart';

class OrdersScreen extends StatefulWidget {
  final OrdersController orders;
  final bool embedded;
  final VoidCallback? onBrowseProducts;

  OrdersScreen({
    super.key,
    required this.orders,
    this.embedded = false,
    this.onBrowseProducts,
  });

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  bool _selecting = false;
  final Set<String> _selected = {};

  String _dateLabel(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}/${date.year} · $hour:$minute';
  }

  double _stageProgress(OrderStatus status) {
    switch (status) {
      case OrderStatus.received: return 0.08;
      case OrderStatus.reviewing: return 0.3;
      case OrderStatus.preparing: return 0.55;
      case OrderStatus.ready: return 0.8;
      case OrderStatus.completed: return 1.0;
      case OrderStatus.cancelled: return 0.0;
    }
  }

  void _browseProducts(BuildContext context) {
    if (widget.embedded && widget.onBrowseProducts != null) {
      widget.onBrowseProducts!();
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _shareOrder(OrderModel order) async {
    final buffer = StringBuffer();
    buffer.writeln('🧾 طلب من ${AppConstants.storeName}');
    buffer.writeln('رقم الطلب: ${order.id}');
    buffer.writeln('التاريخ: ${_dateLabel(order.createdAt)}');
    buffer.writeln('الحالة: ${orderStatusLabel(order.status)}');
    buffer.writeln('──────────────');
    buffer.writeln('الأصناف:');
    for (final item in order.items) {
      buffer.writeln('• ${item.product.name} × ${item.quantity} = ${AppConstants.formatMoney((item.product.price * item.quantity))}');
    }
    buffer.writeln('──────────────');
    buffer.writeln('الإجمالي: ${AppConstants.formatMoney(order.total)}');
    if (order.note != null && order.note!.isNotEmpty) {
      buffer.writeln('ملاحظة: ${order.note}');
    }
    await Share.share(buffer.toString(), subject: 'طلب ${order.id}');
  }

  Future<void> _confirmDelete(List<String> ids, String title) async {
    if (ids.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: Text(
          'سيتم إزالة ${ids.length} طلب من سجلّك على هذا الهاتف فقط، ولن يؤثر ذلك على سجل المتجر.',
          style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary, height: 1.6),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('حذف', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F))),
          ),
        ],
      ),
    );
    if (ok != true) return;
    for (final id in ids) {
      widget.orders.dismissOrder(id);
    }
    if (!mounted) return;
    setState(() {
      _selected.clear();
      _selecting = false;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primary,
          margin: EdgeInsets.fromLTRB(20, 0, 20, 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: Duration(milliseconds: 1500),
          content: Text(
            'تم حذف ${ids.length} طلب من سجلّك',
            style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: !widget.embedded,
        child: ListenableBuilder(
          listenable: widget.orders,
          builder: (context, child) {
            final items = widget.orders.orders;
            return Column(
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
                  child: Row(
                    children: [
                      if (widget.embedded) ...[
                        const AppDrawerButton(),
                        const SizedBox(width: 10),
                      ],
                      if (!widget.embedded) ...[
                        BackButton(color: AppColors.primary),
                        SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selecting ? 'محدد: ${_selected.length}' : 'طلباتي',
                              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                            ),
                            if (!_selecting)
                              Text(
                                items.isEmpty ? 'سجل طلباتك يظهر هنا' : '${items.length} طلب في سجلّك',
                                style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary),
                              ),
                          ],
                        ),
                      ),
                      if (items.isNotEmpty) ...[
                        if (_selecting) ...[
                          IconButton(
                            icon: Icon(Icons.delete_outline, color: Color(0xFFD32F2F)),
                            tooltip: 'حذف المحدد',
                            onPressed: _selected.isEmpty ? null : () => _confirmDelete(_selected.toList(), 'حذف الطلبات المحددة'),
                          ),
                          IconButton(
                            icon: Icon(Icons.close, color: AppColors.textSecondary),
                            tooltip: 'إلغاء التحديد',
                            onPressed: () => setState(() {
                              _selecting = false;
                              _selected.clear();
                            }),
                          ),
                        ] else ...[
                          IconButton(
                            icon: Icon(Icons.checklist_outlined, color: AppColors.primary),
                            tooltip: 'تحديد متعدد',
                            onPressed: () => setState(() => _selecting = true),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete_sweep_outlined, color: Color(0xFFD32F2F)),
                            tooltip: 'حذف الكل',
                            onPressed: () => _confirmDelete(items.map((o) => o.id).toList(), 'حذف كل الطلبات'),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? _buildEmpty(context)
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 120),
                          itemCount: items.length,
                          separatorBuilder: (context, index) => SizedBox(height: 12),
                          itemBuilder: (context, index) => _buildCard(context, items[index], index),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.receipt_long_outlined, size: 44, color: AppColors.primary),
            ),
            SizedBox(height: 16),
            Text('لا توجد طلبات بعد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            SizedBox(height: 6),
            Text('أتمم أول طلب لك ليظهر سجله هنا.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
            SizedBox(height: 24),
            GestureDetector(
              onTap: () => _browseProducts(context),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text('تصفح المنتجات', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, OrderModel order, int index) {
    final statusColor = orderStatusColor(order.status);
    final isSelected = _selected.contains(order.id);
    final isCancelled = order.status == OrderStatus.cancelled;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + (index * 40).clamp(0, 240)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(offset: Offset(0, 14 * (1 - value)), child: child),
      ),
      child: GestureDetector(
        onTap: () {
          if (_selecting) {
            setState(() {
              if (isSelected) {
                _selected.remove(order.id);
              } else {
                _selected.add(order.id);
              }
            });
          } else {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => OrderTrackingScreen(order: order, orders: widget.orders)),
            );
          }
        },
        child: Container(
          padding: EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.06) : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: isSelected ? AppColors.primary : AppColors.divider),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: Offset(0, 4)),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  if (_selecting)
                    Padding(
                      padding: EdgeInsetsDirectional.only(end: 10),
                      child: Icon(
                        isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: isSelected ? AppColors.primary : AppColors.divider,
                        size: 22,
                      ),
                    ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(order.id, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                    child: Text(orderStatusLabel(order.status), style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
                  ),
                  if (!_selecting) ...[
                    SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _shareOrder(order),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.share_outlined, size: 16, color: AppColors.primary),
                      ),
                    ),
                    SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _confirmDelete([order.id], 'حذف الطلب ${order.id}'),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(color: Color(0xFFD32F2F).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.delete_outline, size: 16, color: Color(0xFFD32F2F)),
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: _stageProgress(order.status),
                  minHeight: 5,
                  backgroundColor: isCancelled ? Color(0xFFD32F2F).withValues(alpha: 0.15) : AppColors.background,
                  valueColor: AlwaysStoppedAnimation<Color>(isCancelled ? Color(0xFFD32F2F) : AppColors.primary),
                ),
              ),
              SizedBox(height: 10),
              Row(
                children: [
                  Text(_dateLabel(order.createdAt), style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                  SizedBox(width: 6),
                  Text('• ${order.itemCount} صنف', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                  Spacer(),
                  Text(AppConstants.formatMoney(order.total), style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}