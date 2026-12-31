import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/ai_bridge.dart';
import '../theme/app_theme.dart';
import '../../features/ai/ai_chat_screen.dart';

class DraggableAiFab extends StatefulWidget {
  const DraggableAiFab({super.key});
  @override
  State<DraggableAiFab> createState() => _DraggableAiFabState();
}

class _DraggableAiFabState extends State<DraggableAiFab> with SingleTickerProviderStateMixin {
  Offset _pos = const Offset(16, 420);
  bool _loaded = false;
  bool _open = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final dx = p.getDouble('ai_fab_dx');
    final dy = p.getDouble('ai_fab_dy');
    if (!mounted) return;
    setState(() {
      if (dx != null && dy != null) _pos = Offset(dx, dy);
      _loaded = true;
    });
  }

  Future<void> _savePos() async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('ai_fab_dx', _pos.dx);
    await p.setDouble('ai_fab_dy', _pos.dy);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _clamp(Size size) {
    final dx = _pos.dx.clamp(8.0, size.width - 64.0);
    final dy = _pos.dy.clamp(8.0, size.height - 140.0);
    _pos = Offset(dx, dy);
  }

  Future<void> _hide(BuildContext ctx) async {
    final messenger = ScaffoldMessenger.of(ctx);
    await AiBridge.setFab(false);
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primary,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Text('أُخفي الزر العائم — تقدر ترجعه من تخصيص التسوق', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AiBridge.fabEnabled,
      builder: (context, _) {
        if (!AiBridge.fabEnabled.value || !_loaded) return const SizedBox.shrink();
        final size = MediaQuery.of(context).size;
        _clamp(size);
        return Stack(
          children: [
            if (_open)
              Positioned(
                left: 10,
                right: 10,
                top: size.height * 0.10,
                bottom: 100,
                child: Material(
                  elevation: 24,
                  borderRadius: BorderRadius.circular(26),
                  color: AppColors.background,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Stack(
                      children: [
                        const AiChatScreen(),
                        Positioned(
                          top: 10,
                          left: 10,
                          child: GestureDetector(
                            onTap: () => setState(() => _open = false),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.35), shape: BoxShape.circle),
                              child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Positioned(
              left: _pos.dx,
              top: _pos.dy,
              child: GestureDetector(
                onPanUpdate: (d) => setState(() => _pos = _pos + d.delta),
                onPanEnd: (_) => _savePos(),
                onLongPress: () => _hide(context),
                onTap: () => setState(() => _open = !_open),
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) => Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: AppColors.primary.withValues(alpha: 0.35 + _pulse.value * 0.2), blurRadius: 16 + _pulse.value * 8, offset: const Offset(0, 6)),
                      ],
                      border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(_open ? Icons.close_rounded : Icons.auto_awesome_rounded, color: Colors.white, size: 20), const Text('مساعد', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700))]),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}