import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum MascotMood { idle, happy, sad, checking }

class GhanimaMascot extends StatefulWidget {
  final double size;
  final double watch;
  final bool cover;
  final MascotMood mood;

  const GhanimaMascot({
    super.key,
    this.size = 140,
    this.watch = 0,
    this.cover = false,
    this.mood = MascotMood.idle,
  });

  @override
  State<GhanimaMascot> createState() => _GhanimaMascotState();
}

class _GhanimaMascotState extends State<GhanimaMascot> with TickerProviderStateMixin {
  late final AnimationController _idle;
  late final AnimationController _blink;
  late final AnimationController _watchC;
  late final AnimationController _coverC;
  late final AnimationController _moodC;
  Timer? _blinkTimer;
  final math.Random _rnd = math.Random();

  double _wFrom = 0, _wTo = 0;
  double _cFrom = 0, _cTo = 0;
  double _mFrom = 0, _mTo = 0;

  double get _watch => Tween<double>(begin: _wFrom, end: _wTo).evaluate(CurvedAnimation(parent: _watchC, curve: Curves.easeOutCubic));
  double get _cover => Tween<double>(begin: _cFrom, end: _cTo).evaluate(CurvedAnimation(parent: _coverC, curve: Curves.easeOutBack));
  double get _mood => Tween<double>(begin: _mFrom, end: _mTo).evaluate(CurvedAnimation(parent: _moodC, curve: Curves.easeOutCubic));

  static double _moodVal(MascotMood m) {
    switch (m) {
      case MascotMood.happy: return 1;
      case MascotMood.sad: return -1;
      default: return 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
    _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 140));
    _watchC = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
    _coverC = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
    _moodC = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
    _wTo = widget.watch;
    _cTo = widget.cover ? 1 : 0;
    _mTo = _moodVal(widget.mood);
    _watchC.value = 1;
    _coverC.value = 1;
    _moodC.value = 1;
    _scheduleBlink();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(Duration(milliseconds: 1800 + _rnd.nextInt(2600)), () async {
      if (!mounted) return;
      await _blink.forward(from: 0);
      if (!mounted) return;
      await _blink.reverse();
      if (mounted) _scheduleBlink();
    });
  }

  @override
  void didUpdateWidget(covariant GhanimaMascot old) {
    super.didUpdateWidget(old);
    if (old.watch != widget.watch) {
      _wFrom = _watch;
      _wTo = widget.watch;
      _watchC.forward(from: 0);
    }
    if (old.cover != widget.cover) {
      _cFrom = _cover;
      _cTo = widget.cover ? 1 : 0;
      _coverC.forward(from: 0);
    }
    if (old.mood != widget.mood) {
      _mFrom = _mood;
      _mTo = _moodVal(widget.mood);
      _moodC.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _idle.dispose();
    _blink.dispose();
    _watchC.dispose();
    _coverC.dispose();
    _moodC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_idle, _blink, _watchC, _coverC, _moodC]),
      builder: (context, _) => CustomPaint(
        size: Size(widget.size, widget.size),
        painter: _MascotPainter(
          watch: _watch,
          cover: _cover,
          mood: _mood,
          blink: _blink.value,
          breath: math.sin(_idle.value * math.pi),
          primary: AppColors.primary,
          primaryDark: AppColors.primaryDark,
          surface: AppColors.surface,
          accent: AppColors.secondary,
          ink: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  final double watch, cover, mood, blink, breath;
  final Color primary, primaryDark, surface, accent, ink;

  _MascotPainter({
    required this.watch,
    required this.cover,
    required this.mood,
    required this.blink,
    required this.breath,
    required this.primary,
    required this.primaryDark,
    required this.surface,
    required this.accent,
    required this.ink,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.translate(w / 2, h / 2);
    final s = 1 + breath * 0.02;
    canvas.scale(s, s);

    final bodyRect = RRect.fromLTRBR(-w * 0.34, -h * 0.10, w * 0.34, h * 0.40, Radius.circular(w * 0.16));
    final bodyPaint = Paint()
      ..shader = LinearGradient(colors: [primary, primaryDark], begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(bodyRect.outerRect);
    canvas.drawRRect(bodyRect, bodyPaint);

    final handle = Path()..addArc(Rect.fromLTWH(-w * 0.20, -h * 0.34, w * 0.40, h * 0.40), math.pi, math.pi);
    canvas.drawPath(handle, Paint()..color = primaryDark..style = PaintingStyle.stroke..strokeWidth = w * 0.055..strokeCap = StrokeCap.round);

    final eyeY = -h * 0.00 + h * 0.06;
    final eyeR = w * 0.105;
    final eyeOpen = (1 - blink).clamp(0.08, 1.0);
    for (final side in [-1.0, 1.0]) {
      final cx = side * w * 0.16;
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, eyeY), width: eyeR * 2, height: eyeR * 2 * eyeOpen), Paint()..color = surface);
      if (eyeOpen > 0.25) {
        canvas.drawCircle(Offset(cx + watch * eyeR * 0.42, eyeY + eyeR * 0.10), eyeR * 0.45, Paint()..color = ink);
        canvas.drawCircle(Offset(cx + watch * eyeR * 0.42 - eyeR * 0.14, eyeY - eyeR * 0.12), eyeR * 0.13, Paint()..color = surface);
      }
    }

    if (mood > 0.3) {
      for (final side in [-1.0, 1.0]) {
        canvas.drawCircle(Offset(side * w * 0.26, eyeY + h * 0.10), w * 0.055, Paint()..color = accent.withValues(alpha: 0.35 * mood));
      }
    }

    final my = eyeY + h * 0.16;
    final mouth = Path()
      ..moveTo(-w * 0.13, my)
      ..quadraticBezierTo(0, my + mood * w * 0.16, w * 0.13, my);
    canvas.drawPath(mouth, Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = w * 0.045..strokeCap = StrokeCap.round);

    if (cover > 0.01) {
      final handY = Tween<double>(begin: h * 0.34, end: eyeY).evaluate(AlwaysStoppedAnimation(cover));
      for (final side in [-1.0, 1.0]) {
        final hx = side * w * 0.16;
        final arm = Path()
          ..moveTo(side * w * 0.30, h * 0.30)
          ..quadraticBezierTo(side * w * 0.30, handY + h * 0.10, hx, handY);
        canvas.drawPath(arm, Paint()..color = surface..style = PaintingStyle.stroke..strokeWidth = w * 0.085..strokeCap = StrokeCap.round);
        canvas.drawCircle(Offset(hx, handY), w * 0.105, Paint()..color = surface);
        canvas.drawCircle(Offset(hx, handY), w * 0.105, Paint()..color = primaryDark.withValues(alpha: 0.15)..style = PaintingStyle.stroke..strokeWidth = 2);
      }
    }

    if (mood < -0.3) {
      final tear = Offset(w * 0.16 + watch * eyeR * 0.42, eyeY + eyeR * 1.5);
      canvas.drawOval(Rect.fromCenter(center: tear, width: w * 0.05, height: w * 0.075), Paint()..color = const Color(0xFF4FC3F7).withValues(alpha: -mood));
    }
  }

  @override
  bool shouldRepaint(covariant _MascotPainter old) =>
      old.watch != watch || old.cover != cover || old.mood != mood || old.blink != blink || old.breath != breath || old.primary != primary;
}