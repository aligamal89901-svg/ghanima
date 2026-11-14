import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_theme.dart';

class TourStep {
  final GlobalKey? key;
  final String title;
  final String description;
  final bool circle;

  const TourStep({
    this.key,
    required this.title,
    required this.description,
    this.circle = false,
  });
}

class SpotlightTour {
  static Future<void> show(
    BuildContext context, {
    required List<TourStep> steps,
    required String prefsKey,
    required String finalTitle,
    required String finalDescription,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(prefsKey) ?? false) return;
    await Future.delayed(const Duration(milliseconds: 450));
    if (!context.mounted) return;
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _TourOverlay(
        steps: steps,
        finalTitle: finalTitle,
        finalDescription: finalDescription,
        onFinish: () {
          entry.remove();
          prefs.setBool(prefsKey, true);
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _TourOverlay extends StatefulWidget {
  final List<TourStep> steps;
  final String finalTitle;
  final String finalDescription;
  final VoidCallback onFinish;

  const _TourOverlay({
    required this.steps,
    required this.finalTitle,
    required this.finalDescription,
    required this.onFinish,
  });

  @override
  State<_TourOverlay> createState() => _TourOverlayState();
}

class _TourOverlayState extends State<_TourOverlay>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _next() {
    _anim.reset();
    setState(() => _index += 1);
    _anim.forward();
  }

  Rect? _targetRect() {
    if (_index >= widget.steps.length) return null;
    final key = widget.steps[_index].key;
    if (key == null) return null;
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final offset = box.localToGlobal(Offset.zero);
    return offset & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isFinal = _index >= widget.steps.length;
    final rect = _targetRect();
    final hasHole = !isFinal && rect != null;
    final hole = rect == null
        ? Rect.fromCenter(center: Offset(size.width / 2, size.height / 2), width: 4, height: 4)
        : rect.inflate(widget.steps[_index].circle ? 10 : 6);
    final isCircle = hasHole && widget.steps[_index].circle;

    final bubbleTop = isFinal
        ? null
        : hasHole
            ? (hole.bottom + 210 < size.height ? hole.bottom + 16 : (hole.top - 210 - 16).clamp(16.0, size.height - 226))
            : (size.height - 240) / 2;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _HolePainter(
                hole: hole,
                circle: isCircle,
                dim: isFinal ? 0.78 : 0.72,
                cut: hasHole,
              ),
            ),
          ),
          if (hasHole)
            Positioned.fromRect(
              rect: hole,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
                    borderRadius: isCircle ? null : BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary, width: 2.5),
                  ),
                ),
              ),
            ),
          if (!isFinal)
            Positioned(
              top: bubbleTop,
              left: 24,
              right: 24,
              child: FadeTransition(
                opacity: _anim,
                child: _bubble(
                  title: widget.steps[_index].title,
                  description: widget.steps[_index].description,
                  counter: '${_index + 1} / ${widget.steps.length}',
                  isLast: _index == widget.steps.length - 1,
                ),
              ),
            )
          else
            Center(
              child: FadeTransition(
                opacity: _anim,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 30, offset: const Offset(0, 10)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.request_quote_outlined, color: Colors.white, size: 28),
                        ),
                        const SizedBox(height: 14),
                        Text(widget.finalTitle, textAlign: TextAlign.center, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                        const SizedBox(height: 8),
                        Text(widget.finalDescription, textAlign: TextAlign.center, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, height: 1.7, color: AppColors.textSecondary)),
                        const SizedBox(height: 18),
                        GestureDetector(
                          onTap: widget.onFinish,
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: const Text('ابدأ الاستخدام', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bubble({
    required String title,
    required String description,
    required String counter,
    required bool isLast,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Text(counter, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(description, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, height: 1.6, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          Row(
            children: [
              GestureDetector(
                onTap: widget.onFinish,
                child: const Text('تخطي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _next,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(isLast ? 'فهمت' : 'التالي', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HolePainter extends CustomPainter {
  final Rect hole;
  final bool circle;
  final double dim;
  final bool cut;

  _HolePainter({required this.hole, required this.circle, required this.dim, required this.cut});

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    if (!cut) {
      canvas.drawPath(full, Paint()..color = Colors.black.withValues(alpha: dim));
      return;
    }
    final cutPath = circle
        ? (Path()..addOval(hole))
        : (Path()..addRRect(RRect.fromRectAndRadius(hole, const Radius.circular(14))));
    canvas.drawPath(
      Path.combine(PathOperation.difference, full, cutPath),
      Paint()..color = Colors.black.withValues(alpha: dim),
    );
  }

  @override
  bool shouldRepaint(covariant _HolePainter oldDelegate) =>
      oldDelegate.hole != hole || oldDelegate.circle != circle || oldDelegate.dim != dim || oldDelegate.cut != cut;
}