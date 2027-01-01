import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_drawer_button.dart';
import '../../../home/data/home_repository.dart';
import '../../../home/data/models/category.dart';
import '../../../orders/orders_controller.dart';
import '../../../drivers/drivers_controller.dart';
import '../../../quotes/quotes_controller.dart';
import '../../../quotes/presentation/screens/quote_builder_screen.dart';
import '../../../tools/lists_screen.dart';
import '../../../tools/paste_list_screen.dart';
import '../../../tools/voice_order_screen.dart';
import '../../../tools/family_cart_screen.dart';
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
    widget.cart.restoreFamily();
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

  Widget _thumb(CartItem item, Category? category) {
    final url = item.product.imageUrl;
    if (url != null && url.startsWith('http')) {
      return Image.network(url, fit: BoxFit.contain, errorBuilder: (_, _, _) => Icon(category?.icon ?? Icons.shopping_bag_outlined, color: AppColors.primary, size: 26));
    }
    if (url != null && url.isNotEmpty) {
      try {
        return Image.memory(base64Decode(url), fit: BoxFit.contain, errorBuilder: (_, _, _) => Icon(category?.icon ?? Icons.shopping_bag_outlined, color: AppColors.primary, size: 26));
      } catch (_) {}
    }
    return Icon(category?.icon ?? Icons.shopping_bag_outlined, color: AppColors.primary, size: 26);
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
                _buildTopBar(showClear: !isEmpty && (!widget.cart.isFamily || widget.cart.familyOwner)),
                if (widget.cart.isFamily) _buildFamilyBanner(),
                Expanded(
                  child: isEmpty ? _buildEmptyBody() : _buildItemsList(),
                ),
                _buildQuickActions(),
                if (!isEmpty) _buildSummary(),
                if (!isEmpty) _buildCheckoutBar(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFamilyBanner() {
    final cart = widget.cart;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.family_restroom, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cart.familyOwner ? 'سلة مشتركة — أنت المالك' : 'سلة مشتركة — وضع الإضافة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 2),
                Text('الكود: ${cart.familyCode} • ${cart.familyParticipants} مشارك • الجميع يرى نفس السلة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: Colors.white.withValues(alpha: 0.85))),
              ],
            ),
          ),
          IconButton(
            tooltip: 'نسخ الكود',
            icon: const Icon(Icons.copy_rounded, color: Colors.white, size: 18),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: cart.familyCode ?? ''));
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: AppColors.primary, content: Text('تم نسخ الكود', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white))));
            },
          ),
          IconButton(
            tooltip: 'مغادرة السلة المشتركة',
            icon: const Icon(Icons.logout_rounded, color: Colors.white, size: 18),
            onPressed: () => cart.leaveFamily(),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    final actions = <(IconData, String, Widget)>[
      (Icons.list_alt, 'قوائمي', const ListsScreen()),
      (Icons.content_paste_go, 'لصق قائمة', const PasteListScreen()),
      (Icons.mic_none, 'طلب صوتي', const VoiceOrderScreen()),
      (Icons.family_restroom, 'سلة مشتركة', const FamilyCartScreen()),
    ];
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: actions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (c, i) {
          final (icon, label, screen) = actions[i];
          return GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: AppColors.primary),
                  const SizedBox(width: 5),
                  Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar({required bool showClear}) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
      child: Row(
        children: [
          if (widget.embedded) ...[
            const AppDrawerButton(),
            const SizedBox(width: 10),
          ],
          if (!widget.embedded) ...[
            BackButton(color: AppColors.primary),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Text(
              widget.cart.isFamily ? 'السلة المشتركة' : 'السلة',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (showClear)
            IconButton(
              onPressed: widget.cart.clear,
              icon: Icon(Icons.delete_outline, color: AppColors.textSecondary),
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
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.shopping_cart_outlined, size: 44, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              widget.cart.isFamily ? 'السلة المشتركة فارغة' : 'سلتك فارغة',
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              widget.cart.isFamily ? 'أضف من الرئيسية أو شارك الكود ليضيف أهل البيت.' : 'أضف منتجات من الرئيسية لتظهر هنا.',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _browseProducts,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text('تصفح المنتجات', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: category?.color ?? AppColors.background,
              borderRadius: BorderRadius.circular(11),
            ),
            padding: const EdgeInsets.all(4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _thumb(item, category),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 1),
                Text(
                  '${AppConstants.formatMoney(item.product.price)} • ${item.product.unit}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 6),
                _buildRowStepper(item),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            AppConstants.formatMoney(item.product.price * item.quantity),
            style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildRowStepper(CartItem item) {
    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperIcon(icon: Icons.remove, onTap: () => widget.cart.decrease(item.product)),
          SizedBox(
            width: 22,
            child: Text(
              '${item.quantity}',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
          _StepperIcon(icon: Icons.add, onTap: () => widget.cart.add(item.product)),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('الإجمالي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, color: AppColors.textSecondary)),
              const SizedBox(height: 2),
              Text(
                AppConstants.formatMoney(widget.cart.totalPrice),
                style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ],
          ),
          const Spacer(),
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.store_outlined, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'طريقة الاستلام في الخطوة التالية',
                    textAlign: TextAlign.end,
                    style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10.5, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutBar() {
    final participant = widget.cart.isFamily && !widget.cart.familyOwner;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _openQuote,
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.request_quote_outlined, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text('عرض سعر', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: participant
                ? Container(
                    height: 46,
                    decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.divider)),
                    alignment: Alignment.center,
                    child: Text('المالك يكمل الطلب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                  )
                : GestureDetector(
                    onTap: _openCheckout,
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 17),
                          const SizedBox(width: 7),
                          Text(
                            'إتمام الطلب',
                            style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13.5, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                        ],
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
        width: 30,
        height: 30,
        child: Center(child: Icon(icon, size: 13, color: AppColors.primary)),
      ),
    );
  }
}