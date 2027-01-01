import 'package:flutter/material.dart';
import '../../core/app_constants.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/feature_service.dart';
import '../../core/theme/app_theme.dart';
import 'tools_theme.dart';

class FamilyCartScreen extends StatefulWidget {
  const FamilyCartScreen({super.key});
  @override
  State<FamilyCartScreen> createState() => _FamilyCartScreenState();
}

class _FamilyCartScreenState extends State<FamilyCartScreen> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    final c = await FeatureService.createFamily('سلة البيت');
    await AiBridge.cart.startFamily(id: c['id'] as String, code: c['code'] as String, owner: true);
    if (!mounted) return;
    ToolsUi.toast(context, 'سُلتك المشتركة جاهزة — تظهر في تبويب السلة بالأسفل');
    Navigator.pop(context);
  }

  Future<void> _join() async {
    setState(() => _busy = true);
    final c = await FeatureService.joinFamily(_code.text.trim());
    if (c == null) {
      if (mounted) {
        setState(() => _busy = false);
        ToolsUi.toast(context, 'كود غير صحيح أو منتهي — اطلب كوداً جديداً من صاحب السلة');
      }
      return;
    }
    final me = await FeatureService.me();
    await AiBridge.cart.startFamily(id: c['id'] as String, code: c['code'] as String, owner: c['owner_device'] == me);
    if (!mounted) return;
    ToolsUi.toast(context, 'انضممت للسلة المشتركة — تظهر في تبويب السلة بالأسفل');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cart = AiBridge.cart;
    return ToolsUi.scaffold(
      title: 'سلة مشتركة',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        children: [
          if (cart.isFamily) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                Text(cart.familyOwner ? 'أنت مالك هذه السلة' : 'أنت مشارك في هذه السلة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 8),
                Text(cart.familyCode ?? '', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 4)),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  GestureDetector(
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: cart.familyCode ?? ''));
                      if (!context.mounted) return;
                      ToolsUi.toast(context, 'تم نسخ الكود');
                    },
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.copy_rounded, size: 15, color: Colors.white), const SizedBox(width: 6), Text('نسخ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white))])),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => Share.share('انضم لسلة مشتريات البيت في ${AppConstants.branchShortName} — أدخل الكود: ${cart.familyCode}'),
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.share_rounded, size: 15, color: Colors.white), const SizedBox(width: 6), Text('مشاركة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white))])),
                  ),
                ]),
                const SizedBox(height: 10),
                Text('${cart.totalCount} صنف • ${cart.familyParticipants} مشارك', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white70, fontSize: 12)),
              ]),
            ),
            const SizedBox(height: 14),
            ToolsUi.ghostButton(label: 'مغادرة السلة المشتركة', onTap: () async {
              await cart.leaveFamily();
              if (!context.mounted) return;
              Navigator.pop(context);
            }),
          ] else ...[
            ToolsUi.card(child: Text('السلة المشتركة تعيش في تبويب السلة نفسه: أنشئها أو انضم بكود، وستظهر منتجات الجميع لبعضهم لحظياً، والإضافة من الرئيسية تدخل فيها مباشرة. المالك وحده يكمل الطلب.', style: ToolsUi.body)),
            const SizedBox(height: 16),
            ToolsUi.primaryButton(label: 'إنشاء سلة مشتركة جديدة', icon: Icons.add_home_rounded, busy: _busy, onTap: _create),
            const SizedBox(height: 20),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              style: ToolsUi.body,
              decoration: InputDecoration(
                hintText: 'أدخل كود سلة للانضمام',
                hintStyle: ToolsUi.sub,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.divider)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary)),
              ),
            ),
            const SizedBox(height: 10),
            ToolsUi.ghostButton(label: 'انضم للسلة', onTap: _busy ? null : _join),
          ],
        ],
      ),
    );
  }
}