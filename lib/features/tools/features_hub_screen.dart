import 'package:flutter/material.dart';
import '../../core/app_constants.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ghanima_mascot.dart';
import '../../core/widgets/app_drawer_button.dart';
import 'lists_screen.dart';
import 'paste_list_screen.dart';
import 'family_cart_screen.dart';
import 'voice_order_screen.dart';
import 'ledger_screen.dart';
import 'invoices_screen.dart';
import 'fresh_photo_screen.dart';

class FeaturesHubScreen extends StatefulWidget {
  const FeaturesHubScreen({super.key});
  @override
  State<FeaturesHubScreen> createState() => _FeaturesHubScreenState();
}

class _FeaturesHubScreenState extends State<FeaturesHubScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tiles = <(IconData, String, String, Widget, List<Color>)>[
      (Icons.list_alt_rounded, 'قوائمي الجاهزة', 'مقاضي الأسبوع بضغطة', const ListsScreen(), [const Color(0xFF7B1FA2), const Color(0xFF4A148C)]),
      (Icons.content_paste_go_rounded, 'لصق قائمة ذكي', 'من الواتساب للسلة', const PasteListScreen(), [const Color(0xFF00897B), const Color(0xFF004D40)]),
      (Icons.family_restroom_rounded, 'سلة مشتركة', 'البيت يضيف وأنت تعتمد', const FamilyCartScreen(), [const Color(0xFFE65100), const Color(0xFFBF360C)]),
      (Icons.mic_rounded, 'الطلب الصوتي', 'تكلم ونحن نجهز', const VoiceOrderScreen(), [const Color(0xFFC2185B), const Color(0xFF880E4F)]),
      (Icons.account_balance_wallet_rounded, 'دفتر الحساب', 'الآجل الموثق', const LedgerScreen(), [const Color(0xFF1976D2), const Color(0xFF0D47A1)]),
      (Icons.receipt_long_rounded, 'فواتيري', 'احفظ وشارك', const InvoicesScreen(), [const Color(0xFF5D4037), const Color(0xFF3E2723)]),
      (Icons.photo_camera_rounded, 'صورة الطازج', 'شوف الجودة قبل الطلب', const FreshPhotoScreen(), [const Color(0xFF388E3C), const Color(0xFF1B5E20)]),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Row(
                children: [
                  const AppDrawerButton(light: true),
                  const SizedBox(width: 12),
                  const GhanimaMascot(size: 60, mood: MascotMood.happy),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ميزات ${AppConstants.branchShortName}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                        const SizedBox(height: 4),
                        Text('أدوات تسوّق ذكية تعيش معك يومياً', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white.withValues(alpha: 0.85))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.02,
              ),
              itemCount: tiles.length,
              itemBuilder: (c, i) {
                final (icon, title, sub, screen, colors) = tiles[i];
                final anim = CurvedAnimation(parent: _c, curve: Interval((i * 0.08).clamp(0.0, 0.6), ((i * 0.08) + 0.4).clamp(0.4, 1.0), curve: Curves.easeOutCubic));
                return FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero).animate(anim),
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [colors[0].withValues(alpha: 0.14), colors[1].withValues(alpha: 0.06)], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: colors[0].withValues(alpha: 0.35)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: colors, begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [BoxShadow(color: colors[0].withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
                              ),
                              child: Icon(icon, color: Colors.white, size: 22),
                            ),
                            const Spacer(),
                            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                            const SizedBox(height: 3),
                            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10.5, color: AppColors.textSecondary)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                if (i == 2 && AiBridge.cart.isFamily)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: const Color(0xFF2E9E63).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                                    child: const Text('نشطة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFF2E9E63))),
                                  ),
                                const Spacer(),
                                Icon(Icons.arrow_back_rounded, size: 14, color: colors[0]),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}