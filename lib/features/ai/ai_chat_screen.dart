import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/ai_service.dart';
import '../../core/services/supabase_service.dart';
import '../../features/cart/presentation/screens/cart_screen.dart';
import '../../features/home/data/models/product.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});
  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _Msg {
  final String role;
  final String text;
  final String kind; // text | cards | cart
  final List<Map<String, dynamic>> items;
  final DateTime at;
  _Msg(this.role, this.text, this.at, {this.kind = 'text', this.items = const []});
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
    _msgs.add(_Msg('ai', 'هلا والله! قل لي وش تبغى وخلّه عليّ: أدور لك منتج، أقول لك العروض، أو أتابع لك طلبك.', DateTime.now()));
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

  void _openCart() {
    final cart = AiBridge.cart;
    final orders = AiBridge.orders;
    final drivers = AiBridge.drivers;
    if (cart == null || drivers == null) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => CartScreen(cart: cart, orders: orders, drivers: drivers)));
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _ctrl.text).trim();
    if (text.isEmpty || _busy) return;
    _ctrl.clear();
    setState(() { _msgs.add(_Msg('user', text, DateTime.now())); _busy = true; });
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
          cards.addAll(List<Map<String, dynamic>>.from(d['items'] as List? ?? []));
        }
      }
      if (mounted) {
        setState(() {
          _msgs.add(_Msg('ai', r.reply, DateTime.now()));
          if (cards.isNotEmpty) _msgs.add(_Msg('ai', '', DateTime.now(), kind: 'cards', items: cards));
          if (exec.added.isNotEmpty) {
            _msgs.add(_Msg('ai', 'تمت الإضافة فعلياً للسلة: ${exec.added.join('، ')}', DateTime.now()));
            _msgs.add(_Msg('ai', '', DateTime.now(), kind: 'cart'));
          }
          if (exec.missing.isNotEmpty) {
            _msgs.add(_Msg('ai', 'للأسف غير متوفر حالياً: ${exec.missing.join('، ')} — ما أضفته لك.', DateTime.now()));
          }
          _busy = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _msgs.add(_Msg('ai', 'معذرة، الاتصال انقطع للحظة. جرب مرة ثانية وأنا معك.', DateTime.now())); _busy = false; });
    }
    _jump();
  }

  String _time(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

  Product? _lookup(String id) {
    final hit = SupabaseService.cachedProducts.where((p) => p.id == id).toList();
    return hit.isEmpty ? null : hit.first;
  }

  Widget _productCard(Map<String, dynamic> it) {
    final id = (it['id'] ?? it['product_id'] ?? '') as String;
    final p = _lookup(id);
    final name = (p?.name ?? it['name'] ?? 'منتج') as String;
    final price = (p?.price ?? (it['price'] as num?)?.toDouble() ?? 0);
    final unit = (p?.unit ?? it['unit'] ?? '') as String;
    final img = p?.imageUrl;
    return Container(
      width: 150,
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 130,
            height: 90,
            child: img != null && img.isNotEmpty
                ? Image.network(img, fit: BoxFit.cover, errorBuilder: (_, _, _) => Container(color: AppColors.background, child: Icon(Icons.shopping_bag_outlined, color: AppColors.primary)))
                : Container(color: AppColors.background, child: Icon(Icons.shopping_bag_outlined, color: AppColors.primary)),
          ),
        ),
        const SizedBox(height: 8),
        Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        Text('$price ر.ي ${unit.isNotEmpty ? '• $unit' : ''}', textAlign: TextAlign.right, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () {
            final cart = AiBridge.cart;
            if (cart != null && p != null) {
              cart.addQuantity(p, 1);
              setState(() => _msgs.add(_Msg('ai', 'أضفت لك $name للسلة ✅', DateTime.now())));
              _jump();
            }
          },
          child: Container(
            height: 32,
            decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: Text('أضف للسلة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ),
      ]),
    );
  }

  Widget _cartCard() {
    final cart = AiBridge.cart;
    final items = cart?.items ?? [];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primary, width: 1.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.shopping_basket_rounded, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Text('سلتك الآن', textAlign: TextAlign.right, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const Spacer(),
          Text('${cart?.totalPrice.toStringAsFixed(0) ?? 0} ر.ي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.primary)),
        ]),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Text('سلتك فارغة حالياً.', textAlign: TextAlign.right, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary))
        else
          for (final it in items.take(6))
            Padding(padding: const EdgeInsets.only(bottom: 4), child: Row(children: [
              Expanded(child: Text(it.product.name, textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textPrimary))),
              Text('×${it.quantity}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
            ])),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _openCart,
          child: Container(
            height: 40,
            decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: Text('عرض السلة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    const chips = ['وش العروض اليوم؟', 'دور لي رز', 'وش في سلتي؟', 'وش في مفضلتي؟', 'وين طلبي الآن؟'];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
                Text('يبحث • يضيف للسلة حقيقةً • يتابع طلباتك', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white70, fontSize: 11)),
              ])),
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
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Container(width: 30, height: 30, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle), child: Icon(Icons.auto_awesome_rounded, size: 15, color: AppColors.primary)),
                      const SizedBox(width: 8),
                      FadeTransition(opacity: _pulse, child: Container(width: 7, height: 7, decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle))),
                      const SizedBox(width: 4),
                      FadeTransition(opacity: _pulse, child: Container(width: 7, height: 7, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.6), shape: BoxShape.circle))),
                      const SizedBox(width: 4),
                      FadeTransition(opacity: _pulse, child: Container(width: 7, height: 7, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.3), shape: BoxShape.circle))),
                    ]),
                  );
                }
                final m = _msgs[i];
                final isUser = m.role == 'user';
                if (m.kind == 'cards') {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: SizedBox(height: 210, child: ListView(scrollDirection: Axis.horizontal, children: [for (final it in m.items) _productCard(it)])),
                  );
                }
                if (m.kind == 'cart') {
                  return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: _cartCard());
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (!isUser)
                        Container(width: 30, height: 30, decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), shape: BoxShape.circle), child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 15)),
                      if (!isUser) const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            Text(m.text, textAlign: TextAlign.right, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13.5, height: 1.65, color: isUser ? Colors.white : AppColors.textPrimary)),
                            const SizedBox(height: 4),
                            Text(_time(m.at), style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 9.5, color: isUser ? Colors.white70 : AppColors.textSecondary)),
                          ]),
                        ),
                      ),
                      if (isUser) const SizedBox(width: 8),
                      if (isUser)
                        Container(width: 30, height: 30, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), shape: BoxShape.circle), child: Icon(Icons.person_rounded, size: 16, color: AppColors.primary)),
                    ],
                  ),
                );
              },
            ),
          ),
          if (_msgs.length <= 1)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: chips.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (c, i) => GestureDetector(
                  onTap: () => _send(chips[i]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
                    child: Text(chips[i], style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                  ),
                ),
              ),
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
                  textAlign: TextAlign.right,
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