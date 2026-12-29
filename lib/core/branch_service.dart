import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme/app_theme.dart';

class BranchInfo {
  String get shortName => name;
  String get displayName => id == 2 ? 'تموينات بحران' : 'تموينات غنيمة';
  final int id;
  final String name;
  final String logoUrl;
  final String address;
  final String phone;
  const BranchInfo(
    this.id,
    this.name, {
    this.logoUrl = '',
    this.address = '',
    this.phone = '',
  });
  factory BranchInfo.fromMap(Map<String, dynamic> m) => BranchInfo(
    (m['id'] as num?)?.toInt() ?? 1,
    (m['name'] ?? '').toString(),
    logoUrl: ((m['id'] as num?)?.toInt() ?? 1) == 2
        ? 'assets/images/bahrain_logo.jpg'
        : 'assets/images/store_logo.png',
    address: (m['address'] ?? '').toString(),
    phone: (m['phone'] ?? '').toString(),
  );
}

class BranchService {
  static int selectedId = 1;
  static List<BranchInfo> branches = const [
    BranchInfo(1, 'غنيمة', logoUrl: 'assets/images/store_logo.png'),
    BranchInfo(
      2,
      'تموينات بحران',
      address: 'العقاد بجانب مسجد البر بالعقاد',
      logoUrl: 'assets/images/bahrain_logo.jpg',
    ),
  ];
  static BranchInfo get selected => branches.firstWhere(
    (b) => b.id == selectedId,
    orElse: () => branches.first,
  );
  static String nameFor(int id) {
    if (id == 0) return 'الفرعان معاً';
    return branches
        .firstWhere((b) => b.id == id, orElse: () => BranchInfo(id, 'فرع $id'))
        .name;
  }

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      selectedId = prefs.getInt('selected_branch_id') ?? 1;
    } catch (_) {}
    try {
      final rows = await Supabase.instance.client
          .from('branches')
          .select()
          .eq('is_active', true)
          .order('id');
      final list = (rows as List)
          .map((e) => BranchInfo.fromMap(Map<String, dynamic>.from(e as Map)))
          .where((b) => b.name.isNotEmpty)
          .toList();
      if (list.isNotEmpty) branches = list;
      if (!branches.any((b) => b.id == selectedId)) {
        selectedId = branches.first.id;
      }
      ThemeController.instance.setBranch(selectedId);
    } catch (_) {}
  }

  static Future<void> select(int id) async {
    selectedId = id;
    ThemeController.instance.setBranch(id);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('selected_branch_id', id);
    } catch (_) {}
  }
}

/// شاشة اختيار الفرع.
///
/// الأنيميشنات مبنية على أدوات Flutter المدمجة (Staggered / Implicit
/// Animations) بدل إضافة مكتبة خارجية: دخول متدرج للبطاقتين، استجابة
/// للمس والاختيار، خلفية حيّة خفيفة، وانتقال سلس إلى الشاشة التالية.
/// كل الحركات قصيرة وتعمل على Transform/Opacity فقط حتى لا تبطئ الهاتف،
/// وتُعطَّل تلقائياً عند تفعيل «تقليل الحركة» في إعدادات الجهاز.
class BranchPickerScreen extends StatefulWidget {
  final Widget next;
  final Future<void> Function(int branchId) onSelected;
  const BranchPickerScreen({
    super.key,
    required this.next,
    required this.onSelected,
  });
  @override
  State<BranchPickerScreen> createState() => _BranchPickerScreenState();
}

class _BranchPickerScreenState extends State<BranchPickerScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _ambient;
  late final Animation<double> _headerIn;
  late final Animation<double> _firstCardIn;
  late final Animation<double> _secondCardIn;
  late final Animation<double> _footerIn;

  bool _loading = true;
  bool _reduceMotion = false;
  int? _pressedId;
  int? _choosingId;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
    _headerIn = _interval(0, 0.45, Curves.easeOutCubic);
    _firstCardIn = _interval(0.22, 0.78, Curves.easeOutBack);
    _secondCardIn = _interval(0.38, 0.94, Curves.easeOutBack);
    _footerIn = _interval(0.62, 1, Curves.easeOutCubic);
    BranchService.load().then((_) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (_reduceMotion) {
        _intro.value = 1;
      } else {
        _intro.forward(from: 0);
        _ambient.repeat(reverse: true);
      }
    });
  }

  Animation<double> _interval(double begin, double end, Curve curve) {
    return CurvedAnimation(
      parent: _intro,
      curve: Interval(begin, end, curve: curve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _intro.dispose();
    _ambient.dispose();
    super.dispose();
  }

  Future<void> _choose(BranchInfo b) async {
    if (_choosingId != null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _choosingId = b.id;
      _pressedId = null;
    });
    try {
      await BranchService.select(b.id);
      await widget.onSelected(b.id);
      // مهلة قصيرة حتى يرى المستخدم حركة تأكيد الاختيار قبل الانتقال.
      if (!_reduceMotion) {
        await Future<void>.delayed(const Duration(milliseconds: 520));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _choosingId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر فتح الفرع، حاول مرة أخرى')),
        );
      }
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: _reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 650),
        pageBuilder: (_, _, _) => widget.next,
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.045),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.965, end: 1).animate(curved),
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }

  /// دخول متدرج: شفافية + انزلاق + تكبير خفيف.
  Widget _reveal(
    Animation<double> animation,
    Widget child, {
    double dx = 0,
    double dy = 28,
  }) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (_, child) {
        final t = animation.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(dx * (1 - t), dy * (1 - t)),
            child: Transform.scale(scale: 0.94 + 0.06 * t, child: child),
          ),
        );
      },
    );
  }

  Widget _orb(Color color, double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: opacity), color.withValues(alpha: 0)],
        ),
      ),
    );
  }

  Widget _background(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: dark
                  ? const [Color(0xFF17121B), Color(0xFF101A14), Color(0xFF141118)]
                  : const [Color(0xFFFFF3F7), Color(0xFFFFFDF4), Color(0xFFEFF9F2)],
            ),
          ),
        ),
        // هالات لونية تنساب ببطء خلف المحتوى (RepaintBoundary حتى لا
        // تُعاد إعادة رسم البطاقات مع كل إطار).
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ambient,
            builder: (_, _) {
              final wave = math.sin(_ambient.value * math.pi * 2);
              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: -90 + wave * 18,
                    right: -70,
                    child: _orb(const Color(0xFFC2185B), 300, dark ? 0.30 : 0.20),
                  ),
                  Positioned(
                    bottom: -110 - wave * 16,
                    left: -80,
                    child: _orb(const Color(0xFF0B6B3A), 320, dark ? 0.30 : 0.18),
                  ),
                  Positioned(
                    top: 210 + wave * 10,
                    left: 26,
                    child: _orb(const Color(0xFFD97706), 90, 0.16),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        AnimatedBuilder(
          animation: _ambient,
          builder: (_, child) {
            final float = math.sin(_ambient.value * math.pi * 2) * 4;
            return Transform.translate(offset: Offset(0, float), child: child);
          },
          child: Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFFC2185B), Color(0xFF8E1043)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFC2185B).withValues(alpha: 0.38),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: const Icon(
              Icons.storefront_rounded,
              size: 48,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'اختر الفرع',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 34,
            height: 1.15,
            fontWeight: FontWeight.w900,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'أهلاً بك! لكل فرع منتجاته وعروضه وسلته الخاصة',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15.5,
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _branchCard(BuildContext context, BranchInfo b, int index) {
    final scheme = Theme.of(context).colorScheme;
    final accent = b.id == 2 ? const Color(0xFF0B6B3A) : const Color(0xFFC2185B);
    final accent2 = b.id == 2 ? const Color(0xFFD97706) : const Color(0xFFF59E0B);
    final pressed = _pressedId == b.id;
    final choosing = _choosingId == b.id;
    final dimmed = _choosingId != null && !choosing;
    final isCurrent = b.id == BranchService.selectedId && _choosingId == null;
    final subtitle = [
      if (b.address.isNotEmpty) b.address,
      if (b.phone.isNotEmpty) b.phone,
    ].join(' • ');
    final entrance = index == 0 ? _firstCardIn : _secondCardIn;

    final card = Semantics(
      button: true,
      label: 'اختيار ${b.displayName}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressedId = b.id),
        onTapUp: (_) => setState(() => _pressedId = null),
        onTapCancel: () => setState(() => _pressedId = null),
        onTap: () => _choose(b),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 320),
          opacity: dimmed ? 0.42 : 1,
          child: AnimatedScale(
            duration: Duration(milliseconds: choosing ? 420 : 170),
            curve: choosing ? Curves.easeOutBack : Curves.easeOutCubic,
            scale: pressed ? 0.962 : (choosing ? 1.025 : 1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color.alphaBlend(
                      accent.withValues(alpha: choosing ? 0.20 : 0.07),
                      scheme.surface,
                    ),
                    scheme.surface,
                  ],
                ),
                border: Border.all(
                  color: accent.withValues(alpha: choosing || pressed ? 0.95 : 0.28),
                  width: choosing || pressed ? 2.2 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: choosing ? 0.42 : 0.16),
                    blurRadius: choosing ? 34 : 20,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Stack(
                  children: [
                    // مسح ضوئي يعبر البطاقة مرة واحدة أثناء الدخول.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: entrance,
                          builder: (_, _) {
                            final t = entrance.value.clamp(0.0, 1.0);
                            return Align(
                              alignment: Alignment(-1.7 + 3.4 * t, 0),
                              child: Transform.rotate(
                                angle: 0.35,
                                child: Container(
                                  width: 54,
                                  height: 220,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0),
                                        Colors.white.withValues(alpha: 0.20),
                                        Colors.white.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          AnimatedRotation(
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutBack,
                            turns: choosing ? -0.035 : 0,
                            child: Container(
                              width: 68,
                              height: 68,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: LinearGradient(colors: [accent, accent2]),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(19),
                                child: b.logoUrl.isEmpty
                                    ? ColoredBox(
                                        color: scheme.surface,
                                        child: Icon(Icons.store_rounded, size: 34, color: accent),
                                      )
                                    : Image.asset(
                                        b.logoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => ColoredBox(
                                          color: scheme.surface,
                                          child: Icon(Icons.store_rounded, size: 34, color: accent),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        b.displayName,
                                        style: TextStyle(
                                          fontSize: 21,
                                          fontWeight: FontWeight.w900,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ),
                                    if (isCurrent) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: accent.withValues(alpha: 0.13),
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          'اختيارك الحالي',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: accent,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  subtitle.isEmpty
                                      ? 'منتجات وعروض وسلة خاصة بهذا الفرع'
                                      : subtitle,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.45,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.shopping_basket_rounded, size: 16, color: accent),
                                    const SizedBox(width: 5),
                                    Text(
                                      choosing ? 'جارٍ فتح الفرع…' : 'اضغط للدخول إلى هذا الفرع',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutBack,
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: choosing || isCurrent
                                  ? LinearGradient(colors: [accent, accent2])
                                  : null,
                              color: choosing || isCurrent
                                  ? null
                                  : accent.withValues(alpha: 0.10),
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 320),
                              transitionBuilder: (child, animation) => ScaleTransition(
                                scale: CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutBack,
                                ),
                                child: FadeTransition(opacity: animation, child: child),
                              ),
                              child: Icon(
                                choosing || isCurrent
                                    ? Icons.check_rounded
                                    : Icons.arrow_back_ios_new_rounded,
                                key: ValueKey(choosing || isCurrent),
                                size: 21,
                                color: choosing || isCurrent ? Colors.white : accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // البطاقة الأولى تنزلق من اليمين والثانية من اليسار (إحساس «هنا أو هنا»).
    return _reveal(entrance, card, dx: index == 0 ? 46 : -46, dy: 18);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            _background(context),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _reveal(_headerIn, _header(context), dy: -24),
                        const SizedBox(height: 34),
                        if (_loading)
                          SizedBox(
                            height: 190,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(color: scheme.primary),
                                const SizedBox(height: 16),
                                Text(
                                  'جارٍ تجهيز الفروع…',
                                  style: TextStyle(color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          )
                        else
                          for (var i = 0; i < BranchService.branches.length; i++) ...[
                            _branchCard(context, BranchService.branches[i], i),
                            if (i != BranchService.branches.length - 1)
                              const SizedBox(height: 16),
                          ],
                        const SizedBox(height: 26),
                        _reveal(
                          _footerIn,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.swap_horiz_rounded,
                                size: 17,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'اختيارك يحدد المنتجات والعروض والسلة المعروضة لك',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          dy: 14,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
