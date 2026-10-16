import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../home/data/home_repository.dart';
import '../../../home/data/models/category.dart';
import '../../../orders/orders_controller.dart';
import '../../../drivers/drivers_controller.dart';
import '../../cart_controller.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  final CartController cart;
  final OrdersController orders;
  final DriversController drivers;
  final bool embedded;
  final VoidCallback? onBrowseProducts;
  final VoidCallback? onBackToHome;

  const CartScreen({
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

  void _browseProducts() {
    if (widget.embedded) {
      widget.onBrowseProducts?.call();
    } else {
      Navigator.of(context).pop();
    }
  }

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
      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
      child: Row(
        children: [
          if (!widget.embedded) ...[
            const BackButton(color: AppColors.primary),
            const SizedBox(width: 4),
          ],
          const Expanded(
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
              icon: const Icon(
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
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.shopping_cart_outlined,
              size: 64,
              color: AppColors.divider,
            ),
            const SizedBox(height: 16),
            const Text(
              'سلتك فارغة',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'أضف منتجات من الرئيسية لتظهر هنا.',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _browseProducts,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.primary),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'تصفح المنتجات',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      itemCount: widget.cart.items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildItemRow(widget.cart.items[index]),
    );
  }

  Widget _buildItemRow(CartItem item) {
    final category = _categoryById[item.product.categoryId];
    return Container(
      padding: const EdgeInsets.all(12),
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
            child: Icon(
              category?.icon ?? Icons.shopping_bag_outlined,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.product.price.toStringAsFixed(2)} ${AppConstants.currency} • ${item.product.unit}',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                _buildRowStepper(item),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            (item.product.price * item.quantity).toStringAsFixed(2),
            style: const TextStyle(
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
      height: 32,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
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
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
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
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(16),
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
              const Text(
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
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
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
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: GestureDetector(
        onTap: _openCheckout,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: Text(
            'إتمام الطلب • ${widget.cart.totalPrice.toStringAsFixed(2)} ${AppConstants.currency}',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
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
      onTap: onTap,
      child: SizedBox(
        width: 34,
        height: 32,
        child: Icon(icon, size: 14, color: AppColors.primary),
      ),
    );
  }
}