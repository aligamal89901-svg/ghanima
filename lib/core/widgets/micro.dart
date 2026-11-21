import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.96});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null ? null : () {
        HapticFeedback.selectionClick();
        widget.onTap!();
      },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class AnimatedCounter extends StatelessWidget {
  final double value;
  final String suffix;
  final TextStyle style;
  final int decimals;
  const AnimatedCounter({super.key, required this.value, required this.style, this.suffix = '', this.decimals = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.toStringAsFixed(decimals)}$suffix', style: style),
    );
  }
}

class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double radius;
  const ShimmerBox({super.key, this.width = double.infinity, this.height = 16, this.radius = 10});

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            begin: Alignment(-1 + 2 * _c.value, 0),
            end: Alignment(1 + 2 * _c.value, 0),
            colors: [AppColors.divider.withValues(alpha: 0.35), AppColors.surface, AppColors.divider.withValues(alpha: 0.35)],
          ),
        ),
      ),
    );
  }
}

class BurstOverlay {
  static void show(BuildContext context) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    late OverlayEntry entry;
    entry = OverlayEntry(builder: (_) => _Burst(onDone: () => entry.remove()));
    overlay.insert(entry);
  }
}

class _Burst extends StatefulWidget {
  final VoidCallback onDone;
  const _Burst({required this.onDone});
  @override
  State<_Burst> createState() => _BurstState();
}

class _BurstState extends State<_Burst> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<_Particle> _parts;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    final palette = [AppColors.primary, AppColors.secondary, const Color(0xFF2E9E63), const Color(0xFFF9A825), const Color(0xFF4FC3F7)];
    _parts = List.generate(26, (i) => _Particle(
      angle: rnd.nextDouble() * 2 * math.pi,
      speed: 0.35 + rnd.nextDouble() * 0.65,
      size: 3 + rnd.nextDouble() * 5,
      color: palette[i % palette.length],
      spin: rnd.nextDouble() * 2 - 1,
    ));
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 950));
    _c.forward().then((_) { if (mounted) widget.onDone(); });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: MediaQuery.of(context).size,
          painter: _BurstPainter(_parts, Curves.easeOutCubic.transform(_c.value)),
        ),
      ),
    );
  }
}

class _Particle {
  final double angle, speed, size, spin;
  final Color color;
  _Particle({required this.angle, required this.speed, required this.size, required this.color, required this.spin});
}

class _BurstPainter extends CustomPainter {
  final List<_Particle> parts;
  final double t;
  _BurstPainter(this.parts, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    for (final p in parts) {
      final d = p.speed * t * size.width * 0.45;
      final pos = center + Offset(math.cos(p.angle) * d, math.sin(p.angle) * d + t * t * 60);
      final opacity = (1 - t).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.spin * t * 6);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 1.6), Radius.circular(p.size * 0.3)), Paint()..color = p.color.withValues(alpha: opacity));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) => old.t != t;
}