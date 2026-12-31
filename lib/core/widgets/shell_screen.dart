import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import '../../core/app_constants.dart';
import '../branch_service.dart';
import '../../core/services/feature_service.dart';
import '../../core/services/notification_service.dart';
import '../../features/account/presentation/screens/account_screen.dart';
import '../../features/ai/ai_chat_screen.dart';
import '../../features/cart/cart_controller.dart';
import '../../features/cart/presentation/screens/cart_screen.dart';
import '../../features/favorites/favorite_controller.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/offers/offers_screen.dart';
import '../../features/orders/orders_controller.dart';
import '../../features/orders/presentation/screens/orders_screen.dart';
import '../../features/quotes/presentation/screens/quotes_screen.dart';
import '../../features/quotes/quotes_controller.dart';
import '../../features/drivers/drivers_controller.dart';
import '../../features/tools/features_hub_screen.dart';
import '../theme/app_theme.dart';
import 'draggable_ai_fab.dart';
import 'floating_bottom_nav.dart';
import '../utils/format.dart';

class ShellScreen extends StatefulWidget {
  final CartController cart;
  final FavoriteController favorites;
  final DriversController drivers;
  final int initialIndex;

  const ShellScreen({
    super.key,
    required this.cart,
    required this.favorites,
    required this.drivers,
    this.initialIndex = 0,
  });

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen>
    with SingleTickerProviderStateMixin {
  late int _index;
  bool _quotesVisited = false;
  final ValueNotifier<String?> _homeCategoryFilter = ValueNotifier<String?>(null);
  final OrdersController _orders = OrdersController();
  final QuotesController _quotes = QuotesController.shared;
  late AnimationController _transitionController;
  late Animation<double> _fade;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    if (_index == 4) _quotesVisited = true;
    _transitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _fade = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _transitionController, curve: Curves.easeOut),
    );
    _scale = Tween<double>(begin: 0.985, end: 1.0).animate(
      CurvedAnimation(parent: _transitionController, curve: Curves.easeOutCubic),
    );
    _transitionController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initPush());
  }

  void _initPush() {
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification != null) {
        NotificationService.instance.show(
          notification.title ?? '',
          notification.body ?? '',
          payload: message.data['route'],
        );
      }
    });
    FirebaseMessaging.onMessageOpenedApp.listen((message) => _openRoute(message.data['route']));
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) _openRoute(message.data['route']);
    });
  }

  void _openRoute(String? route) {
    if (!mounted) return;
    if (route == 'orders') _changeTab(3);
  }

  @override
  void dispose() {
    _transitionController.dispose();
    _homeCategoryFilter.dispose();
    _orders.dispose();
    super.dispose();
  }

  Future<void> _openBahran() async {
    if (widget.cart.totalCount > 0) {
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('التبديل إلى تموينات بحران'), content: const Text('لديك منتجات في سلة الفرع الحالي. ستُحفظ سلة كل فرع على حدة، وستظهر سلة بحران عند التبديل. هل تريد المتابعة؟'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تبديل الفرع'))]));
      if (ok != true || !mounted) return;
    }
    await BranchService.select(2);
    if (!mounted) return;
    setState(() => _index = 4);
  }
  void _changeTab(int newIndex) {
    if (newIndex == 4 && BranchService.selectedId != 2) { _openBahran(); return; }
    if (newIndex == _index) return;
    if (newIndex == 4) _quotesVisited = true;
    _transitionController.reset();
    setState(() => _index = newIndex);
    _transitionController.forward();
  }

  void _shopOffer(String categoryId) {
    _homeCategoryFilter.value = categoryId;
    _changeTab(0);
  }

  void _backToHomeFromCart() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    _changeTab(0);
  }

  void _openAi() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiChatScreen()));
  }

  Future<void> _cartLongPress() async {
    final orders = await FeatureService.lastOrders();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.all(14), child: Text('إعادة طلب فوري', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.textPrimary))),
          if (orders.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text('لا توجد طلبات سابقة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          for (final o in orders)
            ListTile(
              leading: Icon(Icons.receipt_long_rounded, color: AppColors.primary),
              title: Text('طلب ${o['id']}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              subtitle: Text('${o['total']} ر.ي — ${o['status']}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
              trailing: GestureDetector(
                onTap: () async {
                  final items = await FeatureService.orderItems(o['id'] as String);
                  for (final it in items) {
                    widget.cart.addQuantity(FeatureService.productFromRow(it), (it['quantity'] as num).toInt());
                  }
                  if (c.mounted) Navigator.pop(c);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: AppColors.primary, content: Text('أُضيفت عناصر الطلب للسلة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white))));
                    _changeTab(2);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(10)),
                  child: Text('إعادة الطلب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ),
          const SizedBox(height: 10),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: IndexedStack(
                index: _index,
                children: [
                  HomeScreen(
                    cart: widget.cart,
                    favorites: widget.favorites,
                    orders: _orders,
                    drivers: widget.drivers,
                    externalCategoryFilter: _homeCategoryFilter,
                  ),
                  OffersScreen(cart: widget.cart, onShopOffer: _shopOffer),
                  CartScreen(
                    cart: widget.cart,
                    orders: _orders,
                    drivers: widget.drivers,
                    embedded: true,
                    onBrowseProducts: () => _changeTab(0),
                    onBackToHome: _backToHomeFromCart,
                  ),

                  AccountScreen(
                    favorites: widget.favorites,
                    cart: widget.cart,
                    orders: _orders,
                  ),
                  HomeScreen(
                    cart: widget.cart,
                    favorites: widget.favorites,
                    orders: _orders,
                    drivers: widget.drivers,
                    externalCategoryFilter: _homeCategoryFilter,
                  ),
                ],
              ),
            ),
          ),
          const DraggableAiFab(),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: widget.cart,
        builder: (context, child) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.cart.totalCount > 0)
              GestureDetector(
                onTap: () => _changeTab(2),
                child: Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.centerStart, end: AlignmentDirectional.centerEnd),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.shopping_basket_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Text('${widget.cart.totalCount} صنف', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
                      const Spacer(),
                      Text('${widget.cart.totalPrice.toMoney()} ${AppConstants.currency}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13.5, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_left, color: Colors.white70, size: 18),
                    ],
                  ),
                ),
              ),
            FloatingBottomNav(
              selectedIndex: _index,
              cart: widget.cart,
              onTap: _changeTab,
              onAiTap: _openAi,
              onCartLongPress: _cartLongPress,
            ),
          ],
        ),
      ),
    );
  }
}