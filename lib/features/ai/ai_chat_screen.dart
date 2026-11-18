import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/ai_service.dart';
import '../tools/tools_hub_screen.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});
  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> with SingleTickerProviderStateMixin {
  final List<_Msg> _msgs = [];
  final List<Map<String, String>> _history = [];
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _busy = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    _msgs.add(_Msg('ai', 'هلا والله 👋 أنا مساعد غنيمة. أقول لك وش العروض، أدور لك منتجات، وأتابع طلباتك. جرّب تسألني:'));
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
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _ctrl.text).trim();
    if (text.isEmpty || _busy) return;
    _ctrl.clear();
    setState(() { _msgs.add(_Msg('user', text)); _busy = true; });
    _jump();
    try {
      final r = await AiService.ask(text, _history);
      _history.add({'role': 'user', 'content': text});
      _history.add({'role': 'assistant', 'content': r.reply});
      if (_history.length > 12) _history.removeRange(0, _history.length - 12);
      if (mounted) setState(() { _msgs.add(_Msg('ai', r.reply)); _busy = false; });
    } catch (e) {
      if (mounted) setState(() { _msgs.add(_Msg('ai', 'تعذر الاتصال الآن. تأكد من الإنترنت وجرب مرة ثانية.')); _busy = false; });
    }
    _jump();
  }

  @override
  Widget build(BuildContext context) {
    const chips = ['وش العروض اليوم؟', 'دور لي رز', 'وين طلبي الآن؟', 'كم صرفت هذا الشهر؟'];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Row(children: [
              const BackButton(color: Colors.white),
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('مساعد غنيمة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                Text('يبحث • يقترح • يتابع طلباتك', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white70, fontSize: 11)),
              ])),
              IconButton(
                tooltip: 'ميزاتي الذكية',
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ToolsHubScreen())),
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 20),
                ),
              ),
            ]),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              itemCount: _msgs.length + (_busy ? 1 : 0),
              itemBuilder: (c, i) {
                if (i == _msgs.length) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      FadeTransition(opacity: _pulse, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle))),
                      const SizedBox(width: 5),
                      FadeTransition(opacity: _pulse, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.6), shape: BoxShape.circle))),
                      const SizedBox(width: 5),
                      FadeTransition(opacity: _pulse, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.3), shape: BoxShape.circle))),
                    ]),
                  );
                }
                final m = _msgs[i];
                final isUser = m.role == 'user';
                return Align(
                  alignment: isUser ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                    decoration: BoxDecoration(
                      gradient: isUser ? LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]) : null,
                      color: isUser ? null : AppColors.surface,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isUser ? 18 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 18),
                      ),
                      border: isUser ? null : Border.all(color: AppColors.divider),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: Text(m.text, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13.5, height: 1.65, color: isUser ? Colors.white : AppColors.textPrimary)),
                  ),
                );
              },
            ),
          ),
          if (_msgs.length <= 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final ch in chips)
                  ActionChip(
                    label: Text(ch, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.primary)),
                    backgroundColor: AppColors.surface,
                    side: BorderSide(color: AppColors.divider),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onPressed: () => _send(ch),
                  ),
              ]),
            ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.divider),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'اكتب طلبك أو سؤالك...',
                    hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
                    border: InputBorder.none,
                  ),
                ),
              ),
              GestureDetector(
                onTap: _busy ? null : () => _send(),
                child: Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: _busy ? [AppColors.textSecondary, AppColors.textSecondary] : [AppColors.primary, AppColors.primaryDark]),
                    shape: BoxShape.circle,
                  ),
                  child: _busy
                      ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Msg {
  final String role;
  final String text;
  _Msg(this.role, this.text);
}