import '../../core/branch_service.dart';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../core/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/ai_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/widgets/product_image.dart';
import '../../features/cart/presentation/screens/cart_screen.dart';
import '../../features/home/data/models/product.dart';

// هوية مساعد ${AppConstants.branchShortName}: وردي / عنابي (نفس ألوان العلامة)
Color get _rose => AppColors.primary;
Color get _pink => AppColors.primary;
Color get _burgundy => AppColors.primary;
Color get _blush => AppColors.primary.withValues(alpha: 0.12);
String get _f => AppTextStyles.fontFamily;

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});
  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _Msg {
  final String role;
  final String text;
  final String kind;
  final List<Map<String, dynamic>> items;
  final DateTime at;
  _Msg(
    this.role,
    this.text,
    this.at, {
    this.kind = 'text',
    this.items = const [],
  });
}

class _AiChatScreenState extends State<AiChatScreen>
    with SingleTickerProviderStateMixin {
  final List<_Msg> _msgs = [];
  final List<Map<String, String>> _history = [];
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _busy = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _msgs.add(
      _Msg(
        'ai',
        'هلا والله! قل لي وش تبغى وخلّه عليّ: أدور لك منتج، أقول لك العروض، أو أتابع لك طلبك.',
        DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openCart() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CartScreen(
          cart: AiBridge.cart,
          orders: AiBridge.orders,
          drivers: AiBridge.drivers,
        ),
      ),
    );
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _ctrl.text).trim();
    if (text.isEmpty || _busy) return;
    _ctrl.clear();
    setState(() {
      _msgs.add(_Msg('user', text, DateTime.now()));
      _busy = true;
    });
    _jump();
    try {
      final r = await AiService.ask(text, _history);
      _history.add({'role': 'user', 'content': text});
      _history.add({'role': 'assistant', 'content': r.reply});
      if (_history.length > 12) _history.removeRange(0, _history.length - 12);
      final exec = AiService.executeDirectives(r.directives);
      final cards = <Map<String, dynamic>>[];
      for (final d in r.directives) {
        if (d['directive'] == 'product_cards') {
          cards.addAll(
            List<Map<String, dynamic>>.from(d['items'] as List? ?? []),
          );
        }
      }
      if (mounted) {
        setState(() {
          _msgs.add(_Msg('ai', r.reply, DateTime.now()));
          if (cards.isNotEmpty)
            _msgs.add(
              _Msg('ai', '', DateTime.now(), kind: 'cards', items: cards),
            );
          if (exec.added.isNotEmpty) {
            final totalTxt = exec.total > 0
                ? ' — المجموع ${AiService.money(exec.total)} ريال'
                : '';
            _msgs.add(
              _Msg(
                'ai',
                'تمت الإضافة فعلياً للسلة: ${exec.added.join('، ')}$totalTxt',
                DateTime.now(),
              ),
            );
            _msgs.add(_Msg('ai', '', DateTime.now(), kind: 'cart'));
          }
          if (exec.missing.isNotEmpty) {
            _msgs.add(
              _Msg(
                'ai',
                'للأسف غير متوفر حالياً: ${exec.missing.join('، ')} — ما أضفته لك.',
                DateTime.now(),
              ),
            );
          }
          _busy = false;
        });
      }
    } catch (e) {
      final busy = e is AiBusyException;
      if (mounted)
        setState(() {
          _msgs.add(
            _Msg(
              'ai',
              busy
                  ? 'المساعد عليه ضغط هاللحظة — جرّب بعد نصف دقيقة وأنا جاهز.'
                  : 'معذرة، الاتصال انقطع للحظة. جرب مرة ثانية وأنا معك.',
              DateTime.now(),
            ),
          );
          _busy = false;
        });
    }
    _jump();
  }

  String _time(DateTime t) =>
      '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

  Product? _lookup(String id) {
    final hit = SupabaseService.cachedProducts
        .where((p) => p.id == id)
        .toList();
    return hit.isEmpty ? null : hit.first;
  }

  // سبب غياب الصورة: image_url مخزنة كرابط أو base64، وقائمة المنتجات
  // تعرضها عبر ProductImage الذي يفك base64، بينما كانت المحادثة تستخدم
  // Image.network مباشرة فتفشل مع base64 وتظهر أيقونة الحقيبة.
  // الإصلاح: أخذ الصورة من المنتج أو من بيانات البطاقة، تطبيعها،
  // وعرضها بنفس ProductImage المستخدم في قائمة المنتجات.
  String? _imgSrc(Map<String, dynamic> it, Product? p) {
    var s =
        (p?.imageUrl ?? it['image_url'] ?? it['imageUrl'] ?? it['image'] ?? '')
            .toString()
            .trim();
    if (s.isEmpty) return null;
    if (s.startsWith('data:') && s.contains(','))
      s = s.substring(s.indexOf(',') + 1);
    return s;
  }

  Widget _avatar(double size, {double icon = 18}) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final t = _pulse.value;
        return Transform.translate(
          offset: Offset(0, -1.6 * t),
          child: Transform.rotate(
            angle: -0.035 + 0.07 * t,
            child: Transform.scale(
              scale: 1 + 0.045 * t,
              child: _avatarLogo(size),
            ),
          ),
        );
      },
    );
  }

  Widget _avatarLogo(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_rose, _burgundy],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(size * 0.36),
        boxShadow: [
          BoxShadow(
            color: _pink.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.045),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.32),
          child: Image.asset(
            BranchService.selected.logoUrl,
            width: size,
            height: size,
            fit: BoxFit.cover,
            semanticLabel: 'شعار ${AppConstants.branchShortName}',
          ),
        ),
      ),
    );
  }

  Widget _ring(double s, double a) => Container(
    width: s,
    height: s,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white.withValues(alpha: a), width: 16),
    ),
  );

  Widget _header() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_burgundy, _pink, _rose],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(
        children: [
          PositionedDirectional(top: -48, end: -28, child: _ring(132, 0.14)),
          PositionedDirectional(
            bottom: -62,
            start: 64,
            child: _ring(112, 0.10),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 20),
            child: Row(
              children: [
                const BackButton(color: Colors.white),
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.55),
                      width: 1.4,
                    ),
                  ),
                  child: _avatar(46, icon: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'غنّوم • رفيق ${AppConstants.branchShortName}',
                        style: TextStyle(
                          fontFamily: _f,
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Color(0xFF69F0AE),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'يتمايل مرحّباً بك • متصل الآن • يبحث ويتابع طلباتك',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: _f,
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Material(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _msgs.clear();
                        _history.clear();
                        _msgs.add(
                          _Msg(
                            'ai',
                            'غنّوم رجع لك! بدأنا من جديد، وش تبغى اليوم؟',
                            DateTime.now(),
                          ),
                        );
                      });
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _welcome(List<String> chips) {
    final icons = [
      Icons.local_offer_rounded,
      Icons.search_rounded,
      Icons.shopping_basket_rounded,
      Icons.favorite_rounded,
      Icons.receipt_long_rounded,
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _blush, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: _pink.withValues(alpha: 0.09),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Lottie.asset(
                'assets/animations/Welcome_Animation.json',
                width: 64,
                height: 64,
                repeat: true,
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) =>
                    Icon(Icons.waving_hand_rounded, color: _pink, size: 20),
              ),
              const SizedBox(width: 8),
              Text(
                'أنا غنّوم، كيف أخدمك؟',
                style: TextStyle(
                  fontFamily: _f,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'اسألني عن أي منتج أو عرض، أو خلّني أجهز لك طلبك كامل.',
            style: TextStyle(
              fontFamily: _f,
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < chips.length; i++)
                ActionChip(
                  avatar: Icon(icons[i % icons.length], size: 17, color: _pink),
                  label: Text(
                    chips[i],
                    style: TextStyle(
                      fontFamily: _f,
                      fontWeight: FontWeight.w700,
                      color: _burgundy,
                      fontSize: 13,
                    ),
                  ),
                  backgroundColor: const Color(0xFFFFF1F6),
                  side: BorderSide(color: _blush),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(99),
                  ),
                  onPressed: _busy ? null : () => _send(chips[i]),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _productCard(Map<String, dynamic> it) {
    final id = (it['id'] ?? it['product_id'] ?? '').toString();
    final p = _lookup(id);
    final name = (p?.name ?? it['name'] ?? 'منتج').toString();
    final price = (p?.price ?? (it['price'] as num?)?.toDouble() ?? 0);
    final unit = (p?.unit ?? it['unit'] ?? '').toString();
    final img = _imgSrc(it, p);
    return Container(
      width: 152,
      margin: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _blush, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: _pink.withValues(alpha: 0.13),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 84,
                child: ProductImage(
                  url: img,
                  tint: _blush,
                  fallbackIcon: Icons.shopping_bag_rounded,
                  radius: 0,
                  paddingFactor: 0.02,
                ),
              ),
              PositionedDirectional(
                top: 7,
                start: 7,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [_rose, _burgundy]),
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: [
                      BoxShadow(
                        color: _pink.withValues(alpha: 0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    '${price.toStringAsFixed(0)} ر.ي',
                    style: TextStyle(
                      fontFamily: _f,
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(9, 6, 9, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: _f,
                      fontWeight: FontWeight.w900,
                      fontSize: 11.5,
                      height: 1.25,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (unit.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        unit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: _f,
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () {
                      if (p != null) {
                        AiBridge.cart.addQuantity(p, 1);
                        setState(
                          () => _msgs.add(
                            _Msg('ai', 'أضفت لك $name للسلة ✅', DateTime.now()),
                          ),
                        );
                        _jump();
                      }
                    },
                    child: Container(
                      height: 30,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [_rose, _burgundy]),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_shopping_cart_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'أضف للسلة',
                            style: TextStyle(
                              fontFamily: _f,
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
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

  Widget _cartCard() {
    final cart = AiBridge.cart;
    final items = cart.items;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF1F6), Colors.white],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _blush, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: _pink.withValues(alpha: 0.1),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_rose, _burgundy]),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.shopping_basket_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'سلتك الآن',
                  style: TextStyle(
                    fontFamily: _f,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _blush,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${cart.totalPrice.toStringAsFixed(0)} ر.ي',
                  style: TextStyle(
                    fontFamily: _f,
                    color: _burgundy,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text(
              'سلتك فارغة حالياً.',
              style: TextStyle(
                fontFamily: _f,
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            )
          else
            for (final it in items.take(6))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, size: 16, color: _pink),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        it.product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: _f,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '×${it.quantity}',
                      style: TextStyle(
                        fontFamily: _f,
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _openCart,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [_rose, _burgundy]),
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: Text(
                'عرض السلة',
                style: TextStyle(
                  fontFamily: _f,
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(_Msg m) {
    final isUser = m.role == 'user';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[_avatar(30, icon: 16), const SizedBox(width: 8)],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.74,
              ),
              padding: const EdgeInsets.fromLTRB(15, 11, 15, 8),
              decoration: BoxDecoration(
                gradient: isUser
                    ? LinearGradient(
                        colors: [_pink, _burgundy],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      )
                    : null,
                color: isUser ? null : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isUser ? 20 : 5),
                  bottomRight: Radius.circular(isUser ? 5 : 20),
                ),
                border: isUser ? null : Border.all(color: _blush, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: _pink.withValues(alpha: isUser ? 0.28 : 0.07),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    m.text,
                    style: TextStyle(
                      fontFamily: _f,
                      color: isUser ? Colors.white : AppColors.textPrimary,
                      fontSize: 15,
                      height: 1.55,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _time(m.at),
                    style: TextStyle(
                      fontFamily: _f,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: isUser
                          ? Colors.white.withValues(alpha: 0.75)
                          : AppColors.textSecondary,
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

  Widget _typing() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          _avatar(30, icon: 16),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _blush, width: 1.2),
            ),
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    Opacity(
                      opacity: 0.35 + 0.65 * ((_pulse.value + i / 3) % 1),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _pink,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const chips = [
      'وش العروض اليوم؟',
      'دور لي رز',
      'وش في سلتي؟',
      'وش في مفضلتي؟',
      'وين طلبي الآن؟',
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: Stack(
                children: [
                  PositionedDirectional(
                    top: 26,
                    end: -72,
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _blush.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: 36,
                    start: -84,
                    child: Container(
                      width: 214,
                      height: 214,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _blush.withValues(alpha: 0.38),
                      ),
                    ),
                  ),
                  ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.only(top: 8, bottom: 10),
                    itemCount:
                        _msgs.length +
                        (_busy ? 1 : 0) +
                        (_msgs.length <= 1 ? 1 : 0),
                    itemBuilder: (c, i) {
                      if (_msgs.length <= 1 && i == _msgs.length)
                        return _welcome(chips);
                      if (i >= _msgs.length) return _typing();
                      final m = _msgs[i];
                      if (m.kind == 'cards') {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: SizedBox(
                            height: 186,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              children: [
                                for (final it in m.items) _productCard(it),
                              ],
                            ),
                          ),
                        );
                      }
                      if (m.kind == 'cart') {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(54, 6, 16, 6),
                          child: _cartCard(),
                        );
                      }
                      return _bubble(m);
                    },
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: _blush, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: _pink.withValues(alpha: 0.16),
                    blurRadius: 20,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      style: TextStyle(
                        fontFamily: _f,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'اكتب طلبك أو سؤالك...',
                        hintStyle: TextStyle(
                          fontFamily: _f,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _busy ? null : () => _send(),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: _busy
                              ? [
                                  AppColors.textSecondary,
                                  AppColors.textSecondary,
                                ]
                              : [_rose, _burgundy],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _pink.withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _busy
                          ? const Padding(
                              padding: EdgeInsets.all(13),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 21,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
