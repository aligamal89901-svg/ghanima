import 'package:flutter/material.dart';
import '../../core/app_constants.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer_button.dart';
import '../../core/widgets/soft_waves.dart';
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

class _FeaturesHubScreenState extends State<FeaturesHubScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// الأيقونة والاسم والوصف ولون البطاقة، بنفس ترتيب التصميم المرجعي.
  List<(IconData, String, String, Widget, Color)> get _tiles => [
        (Icons.list_alt_rounded, 'قوائمي الجاهزة', 'مقاضي الأسبوع بضغطة', const ListsScreen(), const Color(0xFF7B1FA2)),
        (Icons.content_paste_go_rounded, 'لصق قائمة ذكي', 'من الواتساب للسلة', const PasteListScreen(), const Color(0xFF00897B)),
        (Icons.family_restroom_rounded, 'سلة مشتركة', 'البيت يضيف وأنت تعتمد', const FamilyCartScreen(), const Color(0xFFE65100)),
        (Icons.mic_rounded, 'الطلب الصوتي', 'تكلم ونحن نجهز', const VoiceOrderScreen(), const Color(0xFFC2185B)),
        (Icons.account_balance_wallet_rounded, 'دفتر الحساب', 'الآجل الموثق', const LedgerScreen(), const Color(0xFF1976D2)),
        (Icons.receipt_long_rounded, 'فواتيري', 'احفظ وشارك', const InvoicesScreen(), const Color(0xFF5D4037)),
        (Icons.photo_camera_rounded, 'صورة الطازج', 'شوف الجودة قبل الطلب', const FreshPhotoScreen(), const Color(0xFF388E3C)),
      ];

  @override
  Widget build(BuildContext context) {
    final branch = AppColors.primary;
    final tiles = _tiles;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            PositionedDirectional(
              top: 0,
              start: 0,
              end: 0,
              child: SoftWavesBackground(color: branch, height: 168),
            ),
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 120),
              children: [
                _header(branch),
                const SizedBox(height: 26),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 126,
                  ),
                  itemCount: tiles.length,
                  itemBuilder: (c, i) {
                    final (icon, title, sub, screen, color) = tiles[i];
                    final anim = CurvedAnimation(
                      parent: _c,
                      curve: Interval(
                        (i * 0.07).clamp(0.0, 0.6),
                        ((i * 0.07) + 0.4).clamp(0.4, 1.0),
                        curve: Curves.easeOutCubic,
                      ),
                    );
                    return FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.08),
                          end: Offset.zero,
                        ).animate(anim),
                        child: _card(
                          icon: icon,
                          title: title,
                          sub: sub,
                          color: color,
                          badge: i == 2 && AiBridge.cart.isFamily,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => screen),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(Color branch) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppDrawerButton(circle: true, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'ميزات ${AppConstants.branchShortName}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: branch,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'أدوات تسوّق ذكية تعيش معك يومياً',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card({
    required IconData icon,
    required String title,
    required String sub,
    required Color color,
    required bool badge,
    required VoidCallback onTap,
  }) {
    // كل شيء مثبّت بموضع ثابت داخل البطاقة: مربع الأيقونة أعلى اليمين بنفس الإزاحة،
    // والنص أسفلها ملتصق باليمين بنفس الإزاحة، والسهم والخط بنفس المكان في كل بطاقة.
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.075),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                top: 12,
                end: 12,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: color, size: 21),
                ),
              ),
              PositionedDirectional(
                top: 20,
                start: 12,
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 22,
                  color: color.withValues(alpha: 0.75),
                ),
              ),
              PositionedDirectional(
                start: 12,
                end: 12,
                bottom: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    // الشارة على سطر الوصف نفسه حتى لا تدفع العنوان للأعلى
                    // وتجعله يصطدم بمربع الأيقونة في بطاقة دون أخرى.
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (badge) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'نشطة',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              PositionedDirectional(
                bottom: 7,
                start: 12,
                child: Container(
                  width: 26,
                  height: 3,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
