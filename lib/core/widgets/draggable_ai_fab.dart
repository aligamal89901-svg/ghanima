import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/ai_bridge.dart';
import '../services/ai_service.dart';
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
  bool _busy = false;
  final List<_Mini> _msgs = [];
  final List<Map<String, String>> _history = [];
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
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
    _ctrl.dispose();
    _scroll.dispose();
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

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _busy) return;
    _ctrl.clear();
    setState(() { _msgs.add(_Mini('user', text)); _busy = true; });
    try {
      final r = await AiService.ask(text, _history);
      _history.add({'role': 'user', 'content': text});
      _history.add({'role': 'assistant', 'content': r.reply});
      if (_history.length > 10) _history.removeRange(0, _history.length - 10);
      final added = AiService.executeDirectives(r.directives);
      if (mounted) {
        setState(() {
          _msgs.add(_Mini('ai', r.reply));
          if (added.isNotEmpty) _msgs.add(_Mini('ai', 'وزت في السلة: ${added.join('، ')}'));
          _busy = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _msgs.add(_Mini('ai', 'الاتصال انقطع، جرب ثانية.')); _busy = false; });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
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
                left: 12,
                right: 12,
                bottom: 110,
                child: Material(
                  elevation: 16,
                  borderRadius: BorderRadius.circular(22),
                  color: AppColors.surface,
                  child: Container(
                    height: size.height * 0.46,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          const Expanded(child: Text('مساعد غنيمة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14))),
                          IconButton(tooltip: 'الشاشة الكاملة', icon: const Icon(Icons.open_in_full_rounded, color: Colors.white, size: 16), onPressed: () {
                            setState(() => _open = false);
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiChatScreen()));
                          }),
                          IconButton(icon: const Icon(Icons.close, color: Colors.white, size: 18), onPressed: () => setState(() => _open = false)),
                        ]),
                      ),
                      Expanded(
                        child: ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.all(12),
                          itemCount: _msgs.length + (_busy ? 1 : 0),
                          itemBuilder: (c, i) {
                            if (i == _msgs.length) return const Padding(padding: EdgeInsets.all(8), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))));
                            final m = _msgs[i];
                            final isUser = m.role == 'user';
                            return Align(
                              alignment: isUser ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                              child: Container(
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                constraints: BoxConstraints(maxWidth: size.width * 0.72),
                                decoration: BoxDecoration(
                                  gradient: isUser ? LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]) : null,
                                  color: isUser ? null : AppColors.background,
                                  borderRadius: BorderRadius.circular(14),
                                  border: isUser ? null : Border.all(color: AppColors.divider),
                                ),
                                child: Text(m.text, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, height: 1.6, color: isUser ? Colors.white : AppColors.textPrimary)),
                              ),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                        child: Row(children: [
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textPrimary),
                              decoration: InputDecoration(
                                hintText: 'اكتب طلبك...',
                                hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary),
                                filled: true,
                                fillColor: AppColors.background,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _busy ? null : _send,
                            child: Container(
                              width: 38, height: 38,
                              decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), shape: BoxShape.circle),
                              child: const Icon(Icons.send_rounded, color: Colors.white, size: 17),
                            ),
                          ),
                        ]),
                      ),
                    ]),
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
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: AppColors.primary.withValues(alpha: 0.35 + _pulse.value * 0.2), blurRadius: 16 + _pulse.value * 8, offset: const Offset(0, 6)),
                      ],
                      border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                    ),
                    child: Icon(_open ? Icons.close_rounded : Icons.auto_awesome_rounded, color: Colors.white, size: 24),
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

class _Mini {
  final String role;
  final String text;
  _Mini(this.role, this.text);
}