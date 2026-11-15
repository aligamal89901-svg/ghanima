import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_theme.dart';

class TourStep {
  final GlobalKey? key;
  final String title;
  final String description;
  final bool circle;
  final double radius;

  TourStep({
    this.key,
    required this.title,
    required this.description,
    this.circle = false,
    this.radius = 16,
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
    await Future.delayed(Duration(milliseconds: 450));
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
      duration: Duration(milliseconds: 260),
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

  double _bubbleTop(Size size, Rect? hole, bool isFinal) {
    const bubbleH = 260.0;
    double top;
    if (isFinal || hole == null) {
      top = (size.height - bubbleH) / 2;
    } else if (hole.bottom + bubbleH + 20 < size.height) {
      top = hole.bottom + 14;
    } else if (hole.top - bubbleH - 20 > 16) {
      top = hole.top - bubbleH - 14;
    } else {
      top = (size.height - bubbleH) / 2;
    }
    return top.clamp(16.0, (size.height - bubbleH - 16).clamp(16.0, size.height));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isFinal = _index >= widget.steps.length;
    final rect = _targetRect();
    final hasHole = !isFinal && rect != null;
    final step = isFinal ? null : widget.steps[_index];
    final hole = rect == null
        ? Rect.fromCenter(center: Offset(size.width / 2, size.height / 2), width: 4, height: 4)
        : rect.inflate(step!.circle ? 8 : 4);
    final isCircle = hasHole && step!.circle;
    final radius = step?.radius ?? 16;
    final bubbleTop = _bubbleTop(size, hasHole ? hole : null, isFinal);

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _HolePainter(
                hole: hole,
                circle: isCircle,
                radius: radius,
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
                    borderRadius: isCircle ? null : BorderRadius.circular(radius + 4),
                    border: Border.all(color: AppColors.primary, width: 2),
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
                  padding: EdgeInsets.symmetric(horizontal: 28),
                  child: Container(
                    padding: EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 30, offset: Offset(0, 10)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 18, offset: Offset(0, 6)),
                            ],
                          ),
                          child: Icon(Icons.request_quote_outlined, color: Colors.white, size: 30),
                        ),
                        SizedBox(height: 16),
                        Text(widget.finalTitle, textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                        SizedBox(height: 10),
                        Text(widget.finalDescription, textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13.5, height: 1.8, color: AppColors.textSecondary)),
                        SizedBox(height: 20),
                        GestureDetector(
                          onTap: widget.onFinish,
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            alignment: Alignment.center,
                            child: Text('ابدأ الاستخدام', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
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
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.primary))),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(9)),
                child: Text(counter, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(description, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, height: 1.7, color: AppColors.textSecondary)),
          SizedBox(height: 14),
          Row(
            children: [
              GestureDetector(
                onTap: widget.onFinish,
                child: Text('تخطي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              ),
              Spacer(),
              GestureDetector(
                onTap: _next,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(isLast ? 'فهمت' : 'التالي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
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
  final double radius;
  final double dim;
  final bool cut;

  _HolePainter({
    required this.hole,
    required this.circle,
    required this.radius,
    required this.dim,
    required this.cut,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    if (!cut) {
      canvas.drawPath(full, Paint()..color = Colors.black.withValues(alpha: dim));
      return;
    }
    final cutPath = circle
        ? (Path()..addOval(hole))
        : (Path()..addRRect(RRect.fromRectAndRadius(hole, Radius.circular(radius + 4))));
    canvas.drawPath(
      Path.combine(PathOperation.difference, full, cutPath),
      Paint()..color = Colors.black.withValues(alpha: dim),
    );
  }

  @override
  bool shouldRepaint(covariant _HolePainter oldDelegate) =>
      oldDelegate.hole != hole ||
      oldDelegate.circle != circle ||
      oldDelegate.radius != radius ||
      oldDelegate.dim != dim ||
      oldDelegate.cut != cut;
}