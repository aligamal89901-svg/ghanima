import 'package:flutter/material.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/ai_service.dart';
import '../tools/tools_hub_screen.dart';

class AgentOverlay extends StatefulWidget {
  const AgentOverlay({super.key});
  @override
  State<AgentOverlay> createState() => _AgentOverlayState();
}

class _Msg {
  final String role;
  final String text;
  _Msg(this.role, this.text);
}

class _AgentOverlayState extends State<AgentOverlay> {
  bool _open = false;
  bool _busy = false;
  final List<_Msg> _msgs = [];
  final List<Map<String, String>> _history = [];
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    AiBridge.enabled.addListener(_onEnabled);
  }

  void _onEnabled() {
    if (!AiBridge.enabled.value) _open = false;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AiBridge.enabled.removeListener(_onEnabled);
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _busy) return;
    _ctrl.clear();
    setState(() { _msgs.add(_Msg('user', text)); _busy = true; });
    _jump();
    try {
      final r = await AiService.ask(text, _history);
      _history.add({'role': 'user', 'content': text});
      _history.add({'role': 'assistant', 'content': r.reply});
      if (_history.length > 12) _history.removeRange(0, _history.length - 12);
      setState(() { _msgs.add(_Msg('ai', r.reply)); _busy = false; });
    } catch (e) {
      setState(() { _msgs.add(_Msg('ai', 'تعذر الاتصال بالمساعد: $e')); _busy = false; });
    }
    _jump();
  }

  @override
  Widget build(BuildContext context) {
    if (!AiBridge.enabled.value) return const SizedBox.shrink();
    final mq = MediaQuery.of(context);
    return Stack(
      children: [
        if (_open)
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _open = false),
              child: Container(color: Colors.black.withOpacity(0.25)),
            ),
          ),
        if (_open)
          Positioned(
            left: 12, right: 12, bottom: 130,
            height: mq.size.height * 0.52,
            child: Material(
              elevation: 12,
              borderRadius: BorderRadius.circular(20),
              color: Theme.of(context).cardColor,
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('مساعد غنيمة الذكي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                    IconButton(
                      tooltip: 'ميزاتي الذكية',
                      icon: const Icon(Icons.grid_view_rounded, color: Colors.white),
                      onPressed: () => AiBridge.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const ToolsHubScreen())),
                    ),
                    IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => setState(() => _open = false)),
                  ]),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: _msgs.length + (_busy ? 1 : 0),
                    itemBuilder: (c, i) {
                      if (i == _msgs.length) {
                        return const Padding(
                          padding: EdgeInsets.all(8),
                          child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
                        );
                      }
                      final m = _msgs[i];
                      final isUser = m.role == 'user';
                      return Align(
                        alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          constraints: BoxConstraints(maxWidth: mq.size.width * 0.75),
                          decoration: BoxDecoration(
                            color: isUser ? Theme.of(context).primaryColor.withOpacity(0.12) : Theme.of(context).primaryColor,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(m.text, style: TextStyle(color: isUser ? null : Colors.white, fontSize: 13, height: 1.5)),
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
                        decoration: InputDecoration(
                          hintText: 'دور لي مكرونة، وش العروض، حالة طلبي...',
                          hintStyle: const TextStyle(fontSize: 12),
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(onPressed: _busy ? null : _send, icon: const Icon(Icons.send_rounded)),
                  ]),
                ),
              ]),
            ),
          ),
        Positioned(
          left: 16, bottom: 130,
          child: FloatingActionButton(
            heroTag: 'ai_fab',
            backgroundColor: Theme.of(context).primaryColor,
            onPressed: () => setState(() => _open = !_open),
            child: const Icon(Icons.auto_awesome, color: Colors.white),
          ),
        ),
      ],
    );
  }
}