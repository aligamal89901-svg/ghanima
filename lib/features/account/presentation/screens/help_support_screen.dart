import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import 'support_chat_screen.dart';

class _StatusInfo {
  final String label;
  final String meaning;
  final Color color;
  _StatusInfo(this.label, this.meaning, this.color);
}

final List<_StatusInfo> _statuses = [
  _StatusInfo('تم الاستلام', 'وصل طلبك إلى المتجر وهو بانتظار المراجعة.', const Color(0xFF2E9E63)),
  _StatusInfo('قيد المراجعة', 'يتم التأكد من الأصناف والكميات وتوفرها.', const Color(0xFFE8833A)),
  _StatusInfo('جاري التجهيز', 'يتم تجهيز طلبك وتحضيره للتسليم أو الاستلام.', const Color(0xFFC2185B)),
  _StatusInfo('جاهز للاستلام', 'طلبك جاهز؛ للاستلام من المتجر أو بانتظار المندوب للتوصيل.', const Color(0xFF1E6E42)),
  _StatusInfo('مكتمل', 'تم تسليم الطلب بنجاح.', const Color(0xFF6B7280)),
  _StatusInfo('ملغي', 'تم إلغاء الطلب؛ تواصل مع الدعم للاستفسار.', const Color(0xFFD32F2F)),
];

class HelpSupportScreen extends StatefulWidget {
  HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final Set<int> _open = {};

  Future<void> _launch(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر فتح الرابط', style: TextStyle(fontFamily: AppTextStyles.fontFamily))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('المساعدة والدعم', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                  child: const Icon(Icons.support_agent, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('كيف نقدر نساعدك؟', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 4),
                      Text('تواصل معنا مباشرة أو افتح محادثة دعم ومتابعة ردنا لحظة بلحظة.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white.withValues(alpha: 0.85), height: 1.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => SupportChatScreen())),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.primary),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.chat_outlined, size: 22, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('تواصل مع الدعم', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        const SizedBox(height: 2),
                        Text('محادثة مباشرة مع فريق الدعم، مع إرفاق صور ورسائل جاهزة.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, color: AppColors.textSecondary, height: 1.5)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_left, size: 20, color: AppColors.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ContactCard(
                  icon: Icons.chat,
                  label: 'واتساب',
                  color: const Color(0xFF25D366),
                  onTap: () => _launch('https://wa.me/966571107181'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ContactCard(
                  icon: Icons.mail_outline,
                  label: 'البريد',
                  color: AppColors.primary,
                  onTap: () => _launch('mailto:helpterooai@gmail.com'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text('شرح حالات الطلب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              ),
              GestureDetector(
                onTap: () => setState(() {
                  if (_open.length == _statuses.length) {
                    _open.clear();
                  } else {
                    _open.addAll(List.generate(_statuses.length, (i) => i));
                  }
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    _open.length == _statuses.length ? 'طي الكل' : 'فتح الكل',
                    style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < _statuses.length; i++) _StatusTile(
            info: _statuses[i],
            open: _open.contains(i),
            onTap: () => setState(() {
              if (_open.contains(i)) {
                _open.remove(i);
              } else {
                _open.add(i);
              }
            }),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text('الإصدار ${AppConstants.appVersion} · ${AppConstants.storeName}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  _ContactCard({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  final _StatusInfo info;
  final bool open;
  final VoidCallback onTap;

  _StatusTile({required this.info, required this.open, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: open ? info.color : AppColors.divider),
      ),
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: info.color, shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(info.label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: Icon(Icons.expand_more, size: 20, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Text(info.meaning, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, height: 1.7, color: AppColors.textSecondary)),
            ),
            crossFadeState: open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }
}