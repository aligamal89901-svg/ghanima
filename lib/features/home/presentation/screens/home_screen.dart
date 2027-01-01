import 'dart:async';
import '../../../../core/utils/arabic_search.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../../../core/branch_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_drawer_button.dart';
import '../../../cart/cart_controller.dart';
import '../../../cart/presentation/screens/cart_screen.dart';
import '../../../favorites/favorite_controller.dart';
import '../../../orders/orders_controller.dart';
import '../../../drivers/drivers_controller.dart';
import '../../data/home_repository.dart';
import '../../data/models/category.dart';
import '../../data/models/offer.dart';
import '../../data/models/product.dart';
import '../widgets/category_chips.dart';
import '../widgets/offer_card.dart';
import '../widgets/product_card.dart';

class HomeScreen extends StatefulWidget {
  final CartController cart;
  final FavoriteController favorites;
  final OrdersController orders;
  final DriversController drivers;
  final ValueNotifier<String?>? externalCategoryFilter;

  HomeScreen({
    super.key,
    required this.cart,
    required this.favorites,
    required this.orders,
    required this.drivers,
    this.externalCategoryFilter,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final HomeRepository _repository = MockHomeRepository();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _offersController = ScrollController();

  List<Category> _categories = [];
  List<Product> _products = [];
  List<Offer> _offers = [];
  String _lastSettingsSignature = '';
  Timer? _deltaTimer;

  String? _selectedCategoryId;
  String _searchQuery = '';

  late AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _categories = _repository.getCategories(); _products = _repository.getProducts();
    _offers = _repository.getOffers(); _lastSettingsSignature = ''; _applySeasonalOrder();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _entranceController.forward();
    widget.externalCategoryFilter?.addListener(_onExternalFilter);
    _repository.startAutoRefresh(_onCloudDataChanged);
    _applySeasonalOrder();
    // أول رسم فوراً من الكاش، وبعدها مزامنة صامتة للتغييرات فقط.
    WidgetsBinding.instance.addPostFrameCallback((_) => _silentSync());
    // فحص خفيف للتغييرات (سطر واحد لو تغيّر شي) حتى يوصل السعر/الحالة بسرعة.
    _deltaTimer = Timer.periodic(const Duration(seconds: 90), (_) => _deltaTick());
  }

  Future<void> _applySeasonalOrder() async {
    try {
      final row = await SupabaseService.client.from('store_settings').select('category_order,category_names').eq('branch_id', BranchService.selectedId).maybeSingle();
      final order = List<String>.from((row?['category_order'] as List?) ?? []);
      final names = Map<String, dynamic>.from((row?['category_names'] as Map?) ?? {});
      final signature = '${order.join('|')}::${names.entries.map((e) => '${e.key}=${e.value}').join('|')}';
      if (!mounted || signature == _lastSettingsSignature) return;
      _lastSettingsSignature = signature;
      final base = _repository.getCategories();
      final byId = {for (final c in base) c.id: c};
      setState(() {
        // الأصناف المعروضة = أصناف إعدادات الفرع اللي عندها منتجات ظاهرة فعلاً،
        // بترتيب الإعدادات، وأي صنف ما فيه منتج ما يطلع (ما نعرض صنف فاضي).
        final visibleIds = <String>{
          for (final p in _products)
            if (p.categoryId.trim().isNotEmpty) p.categoryId.trim(),
        };
        final merged = <Category>[];
        void addIfVisible(Category c) {
          if (!visibleIds.contains(c.id)) return;
          if (merged.any((e) => e.id == c.id)) return;
          merged.add(c);
        }
        for (final id in order) {
          final orig = byId[id];
          addIfVisible(Category(
            id: id,
            name: (names[id] as String?) ?? orig?.name ?? id,
            icon: orig?.icon ?? Icons.category_outlined,
            color: orig?.color ?? AppColors.primary.withValues(alpha: 0.08),
          ));
        }
        for (final c in base) {
          addIfVisible(Category(id: c.id, name: (names[c.id] as String?) ?? c.name, icon: c.icon, color: c.color));
        }
        for (final id in visibleIds) {
          addIfVisible(Category(
            id: id,
            name: (names[id] as String?) ?? byId[id]?.name ?? id,
            icon: byId[id]?.icon ?? Icons.category_outlined,
            color: byId[id]?.color ?? AppColors.primary.withValues(alpha: 0.08),
          ));
        }
        _categories = merged;
        if (_selectedCategoryId != null && !merged.any((c) => c.id == _selectedCategoryId)) {
          _selectedCategoryId = null;
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _deltaTimer?.cancel();
    _repository.stopAutoRefresh();
    widget.externalCategoryFilter?.removeListener(_onExternalFilter);
    _searchController.dispose();
    _entranceController.dispose();
    _offersController.dispose();
    super.dispose();
  }

  void _onCloudDataChanged() {
    if (!mounted) return;
    setState(() {
      _categories = _repository.getCategories(); _products = _repository.getProducts();
      _offers = _repository.getOffers(); _lastSettingsSignature = ''; _applySeasonalOrder();
    });
  }

  /// مزامنة صامتة: ما تلمس الشاشة إلا لو رجع شي متغير فعلاً.
  Future<void> _silentSync() async {
    final changed = await SupabaseService.syncAll();
    if (!mounted) return;
    if (changed) {
      setState(() {
        _products = _repository.getProducts();
        _offers = _repository.getOffers();
        _lastSettingsSignature = '';
      });
    }
    await _applySeasonalOrder();
  }

  /// نبضة المزامنة الدورية: ما تعيد رسم أي شي إلا لو وصل تغيير حقيقي.
  Future<void> _deltaTick() async {
    if (!mounted) return;
    final changed = await SupabaseService.syncAll();
    if (!mounted || !changed) return;
    setState(() {
      _products = _repository.getProducts();
      _offers = _repository.getOffers();
    });
  }

  Future<void> _refreshNow() async {
    await SupabaseService.syncAll(full: true);
    if (!mounted) return;
    setState(() {
      _products = _repository.getProducts();
      _offers = _repository.getOffers();
      _lastSettingsSignature = '';
    });
    await _applySeasonalOrder();
  }

  void _onExternalFilter() {
    final value = widget.externalCategoryFilter?.value;
    if (value != null && value != _selectedCategoryId) {
      setState(() => _selectedCategoryId = value);
    }
  }

  void _openCart() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CartScreen(
          cart: widget.cart,
          orders: widget.orders,
          drivers: widget.drivers,
        ),
      ),
    );
  }

  void _onProductAdded(Product product) {
    widget.cart.add(product);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primary,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(milliseconds: 1500),
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'تم إضافة ${product.name} للسلة',
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _scrollOffersForward(double step) {
    if (!_offersController.hasClients) return;
    final target = (_offersController.offset + step)
        .clamp(0.0, _offersController.position.maxScrollExtent);
    _offersController.animateTo(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  List<Product> get _filteredProducts {
    return _products.where((product) {
      final matchesCategory = _selectedCategoryId == null ||
          product.categoryId == _selectedCategoryId;
      final matchesSearch =
          _searchQuery.isEmpty || arabicMatches('${product.name} ${product.categoryId}', _searchQuery);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  Category _categoryFor(Map<String, Category> byId, String id) {
    return byId[id] ?? Category(id: id, name: id, icon: Icons.category_outlined, color: AppColors.primary.withValues(alpha: 0.08));
  }

  Animation<double> _section(double start, double end) {
    return CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  Widget _fadeSlide(Animation<double> animation, Widget child) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
            .animate(animation),
        child: child,
      ),
    );
  }

  Future<void> _switchBranch() async {
    await BranchService.load().timeout(const Duration(seconds: 3), onTimeout: () {});
    if (!mounted) return;
    final chosen = await showDialog<int>(context: context, builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: SimpleDialog(title: const Text('تبديل المحل'), children: BranchService.branches.map((b) => SimpleDialogOption(onPressed: () => Navigator.pop(ctx, b.id), child: Text(b.displayName))).toList())));
    if (chosen == null || chosen == BranchService.selectedId) return;
    await BranchService.select(chosen);
    widget.cart.switchBranch(chosen);
    await SupabaseService.switchToBranch(chosen);
    if (!mounted) return;
    setState(() {
      _products = _repository.getProducts();
      _offers = _repository.getOffers();
      _lastSettingsSignature = '';
    });
    await _applySeasonalOrder();
  }
  @override
  Widget build(BuildContext context) {
    final filtered = _filteredProducts;
    final categoryById = {
      for (final category in _categories) category.id: category,
    };
    final offerWidth = (MediaQuery.of(context).size.width - 32).clamp(0.0, 560.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refreshNow,
          child: CustomScrollView(
            slivers: [
              _buildAppBar(),
              SliverToBoxAdapter(
                child: _fadeSlide(_section(0.1, 0.5), _buildSearch()),
              ),
              if (_offers.isNotEmpty)
                SliverToBoxAdapter(
                  child: _fadeSlide(
                    _section(0.2, 0.6),
                    Column(
                      children: [
                        _buildOffersHeader(),
                        _buildOffers(offerWidth, categoryById),
                      ],
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: _fadeSlide(_section(0.3, 0.7), _buildChips()),
              ),
              _buildGrid(filtered, categoryById),
            ],
          ),
        ),
      ),
    );
  }

  // رأس الشاشة: شريط علوي ينطوي بسلاسة عند التمرير (SliverAppBar)،
  // وفيه زر القائمة وزر السلة في صف واحد بدون أي تداخل.
  Widget _buildAppBar() {
    return SliverAppBar(
      pinned: true,
      primary: false,
      elevation: 0,
      scrolledUnderElevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.10),
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      expandedHeight: 106,
      toolbarHeight: 60,
      automaticallyImplyLeading: false,
      leadingWidth: 58,
      leading: const Padding(
        padding: EdgeInsetsDirectional.only(start: 16, top: 10, bottom: 10),
        child: AppDrawerButton(),
      ),
      titleSpacing: 6,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: BorderRadius.circular(9),
            ),
            child: BranchService.selected.logoUrl.isEmpty
                ? const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 17)
                : ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      BranchService.selected.logoUrl,
                      width: 30,
                      height: 30,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 17),
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          Text(
            'حاضر',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'تبديل المحل',
          iconSize: 22,
          color: AppColors.textSecondary,
          icon: const Icon(Icons.storefront_outlined),
          onPressed: _switchBranch,
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: ListenableBuilder(
            listenable: widget.cart,
            builder: (context, child) {
              final count = widget.cart.totalCount;
              return GestureDetector(
                onTap: _openCart,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Icon(Icons.shopping_cart_outlined, color: AppColors.primary, size: 20),
                    ),
                    if (count > 0)
                      PositionedDirectional(
                        top: -5,
                        end: -5,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                          child: Container(
                            key: ValueKey(count),
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
                            child: Text(
                              '$count',
                              style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Padding(
          padding: const EdgeInsetsDirectional.only(top: kToolbarHeight, start: 16, end: 16),
          child: Align(
            alignment: AlignmentDirectional.bottomStart,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  BranchService.selected.displayName,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'كل ما تحتاجه في مكان واحد',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value.trim()),
        decoration: InputDecoration(
          hintText: 'ابحث عن منتج...',
          hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary),
          prefixIcon: Icon(Icons.search, color: AppColors.textSecondary, size: 22),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(14)), borderSide: BorderSide(color: AppColors.divider)),
          focusedBorder: OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(14)), borderSide: BorderSide(color: AppColors.primary)),
        ),
      ),
    );
  }

  Widget _buildOffersHeader() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('العروض', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  '${toArabicDigits('${_offers.length}')} عروض سارية',
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _scrollOffersForward(MediaQuery.of(context).size.width - 20),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider),
              ),
              child: Icon(Icons.chevron_left, color: AppColors.primary, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOffers(double offerWidth, Map<String, Category> categoryById) {
    return SizedBox(
      height: (offerWidth * 500 / 1200).clamp(172.0, 260.0),
      child: ListView(
        controller: _offersController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
        children: _offers
            .map(
              (offer) => Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: SizedBox(
                  width: offerWidth,
                  child: OfferCard(
                    offer: offer,
                    category: categoryById[offer.categoryId],
                    onShopTap: () => setState(() => _selectedCategoryId = offer.categoryId),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildChips() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 4),
      child: CategoryChips(
        categories: _categories,
        selectedCategoryId: _selectedCategoryId,
        onSelected: (id) => setState(() => _selectedCategoryId = id),
      ),
    );
  }

  Widget _buildGrid(List<Product> filtered, Map<String, Category> categoryById) {
    if (filtered.isEmpty) {
      final isCloudEmpty = _products.isEmpty;
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 40, bottom: 120),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: isCloudEmpty
                      ? Icon(Icons.store_outlined, size: 40, color: AppColors.primary)
                      : Lottie.asset('assets/animations/no_results_magnifying_radar.json', width: 72, height: 72, repeat: true, fit: BoxFit.contain, errorBuilder: (c, e, s) => Icon(Icons.search_off, size: 40, color: AppColors.primary)),
                ),
                const SizedBox(height: 12),
                Text(
                  isCloudEmpty ? 'لا توجد منتجات حاليًا' : 'ما لقينا نتائج مطابقة',
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  isCloudEmpty ? 'نضيف منتجات جديدة باستمرار، تابعنا قريبًا.' : 'جرّب كلمة أخرى أو غيّر الصنف',
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 120),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.64,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = filtered[index];
            return ProductCard(
              product: product,
              category: _categoryFor(categoryById, product.categoryId),
              cart: widget.cart,
              favorites: widget.favorites,
              onAdded: _onProductAdded,
            );
          },
          childCount: filtered.length,
        ),
      ),
    );
  }
}
