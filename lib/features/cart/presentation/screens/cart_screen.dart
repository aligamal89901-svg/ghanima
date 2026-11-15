import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../home/data/home_repository.dart';
import '../../../home/data/models/category.dart';
import '../../../orders/orders_controller.dart';
import '../../../drivers/drivers_controller.dart';
import '../../../quotes/quotes_controller.dart';
import '../../../quotes/presentation/screens/quote_builder_screen.dart';
import '../../cart_controller.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  final CartController cart;
  final OrdersController orders;
  final DriversController drivers;
  final bool embedded;
  final VoidCallback? onBrowseProducts;
  final VoidCallback? onBackToHome;

  CartScreen({
    super.key,
    required this.cart,
    required this.orders,
    required this.drivers,
    this.embedded = false,
    this.onBrowseProducts,
    this.onBackToHome,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final Map<String, Category> _categoryById;

  @override
  void initState() {
    super.initState();
    final repository = MockHomeRepository();
    _categoryById = {
      for (final category in repository.getCategories()) category.id: category,
    };
  }

  void _openCheckout() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CheckoutScreen(
          cart: widget.cart,
          orders: widget.orders,
          drivers: widget.drivers,
          onBackToHome: widget.onBackToHome,
        ),
      ),
    );
  }

  void _openQuote() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => QuoteBuilderScreen(
          controller: QuotesController.shared,
          initialQuantities: {
            for (final item in widget.cart.items) item.product.id: item.quantity,
          },
        ),
      ),
    );
  }

  void _browseProducts() {
    if (widget.embedded) {
      widget.onBrowseProducts?.call();
    } else {
      Navigator.of(context).pop();
    }
  }

  bool _hasImage(String? url) => url != null && url.startsWith('http');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: !widget.embedded,
        child: ListenableBuilder(
          listenable: widget.cart,
          builder: (context, child) {
            final isEmpty = widget.cart.isEmpty;
            return Column(
              children: [
                _buildTopBar(showClear: !isEmpty),
                Expanded(
                  child: isEmpty ? _buildEmptyBody() : _buildItemsList(),
                ),
                if (!isEmpty) _buildSummary(),
                if (!isEmpty) _buildCheckoutBar(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar({required bool showClear}) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
      child: Row(
        children: [
          if (!widget.embedded) ...[
            BackButton(color: AppColors.primary),
            SizedBox(width: 4),
          ],
          Expanded(
            child: Text(
              'السلة',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (showClear)
            IconButton(
              onPressed: widget.cart.clear,
              icon: Icon(
                Icons.delete_outline,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyBody() {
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
              child: Icon(
                Icons.shopping_cart_outlined,
                size: 44,
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'سلتك فارغة',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'أضف منتجات من الرئيسية لتظهر هنا.',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 24),
            GestureDetector(
              onTap: _browseProducts,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'تصفح المنتجات',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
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

  Widget _buildItemsList() {
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
      itemCount: widget.cart.items.length,
      separatorBuilder: (context, index) => SizedBox(height: 12),
      itemBuilder: (context, index) => _buildItemRow(widget.cart.items[index]),
    );
  }

  Widget _buildItemRow(CartItem item) {
    final category = _categoryById[item.product.categoryId];
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: category?.color ?? AppColors.background,
              borderRadius: BorderRadius.circular(14),
            ),
            padding: EdgeInsets.all(5),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _hasImage(item.product.imageUrl)
                  ? Image.network(
                      item.product.imageUrl!,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stack) => Icon(
                        category?.icon ?? Icons.shopping_bag_outlined,
                        color: AppColors.primary,
                        size: 26,
                      ),
                    )
                  : Icon(
                      category?.icon ?? Icons.shopping_bag_outlined,
                      color: AppColors.primary,
                      size: 26,
                    ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  '${item.product.price.toStringAsFixed(2)} ${AppConstants.currency} • ${item.product.unit}',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 8),
                _buildRowStepper(item),
              ],
            ),
          ),
          SizedBox(width: 8),
          Text(
            (item.product.price * item.quantity).toStringAsFixed(2),
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRowStepper(CartItem item) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperIcon(
            icon: Icons.remove,
            onTap: () => widget.cart.decrease(item.product),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '${item.quantity}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          _StepperIcon(
            icon: Icons.add,
            onTap: () => widget.cart.add(item.product),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Container(
      margin: EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الإجمالي',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${widget.cart.totalPrice.toStringAsFixed(2)} ${AppConstants.currency}',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.store_outlined, size: 16, color: AppColors.textSecondary),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'يمكنك اختيار طريقة الاستلام في الخطوة التالية',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _openQuote,
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.request_quote_outlined, size: 18, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text(
                      'عرض سعر',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: _openCheckout,
              child: Container(
                height: 54,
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
                  'إتمام الطلب • ${widget.cart.totalPrice.toStringAsFixed(2)} ${AppConstants.currency}',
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
    );
  }
}

class _StepperIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepperIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(child: Icon(icon, size: 15, color: AppColors.primary)),
      ),
    );
  }
}