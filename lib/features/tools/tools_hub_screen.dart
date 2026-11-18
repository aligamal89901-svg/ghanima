import 'package:flutter/material.dart';
import '../../core/services/child_lock.dart';
import '../../core/theme/app_theme.dart';
import 'tools_theme.dart';
import 'lists_screen.dart';
import 'paste_list_screen.dart';
import 'family_cart_screen.dart';
import 'voice_order_screen.dart';
import 'ledger_screen.dart';
import 'invoices_screen.dart';
import 'fresh_photo_screen.dart';

class ToolsHubScreen extends StatelessWidget {
  const ToolsHubScreen({super.key});

  Future<void> _lockDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('🔒 رمز قفل الأطفال', style: ToolsUi.title),
        content: TextField(controller: ctrl, keyboardType: TextInputType.number, maxLength: 6, obscureText: true, style: ToolsUi.body, decoration: InputDecoration(hintText: 'اتركه فارغاً للتعطيل', hintStyle: ToolsUi.sub)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('إلغاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text('حفظ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary))),
        ],
      ),
    );
    if (ok == true) {
      if (ctrl.text.isEmpty) {
        await ChildLock.clear();
      } else {
        await ChildLock.setPin(ctrl.text);
      }
      if (context.mounted) ToolsUi.toast(context, 'تم حفظ إعداد القفل');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, String, Widget)>[
      ('📋', 'قوائمي الجاهزة', 'مقاضي الأسبوع والعزيمة بضغطة', const ListsScreen()),
      ('📝', 'لصق قائمة ذكي', 'الصق من الواتساب ونجهزها', const PasteListScreen()),
      ('👨‍👩‍👧', 'سلة البيت المشتركة', 'العائلة تضيف وأنت تعتمد', const FamilyCartScreen()),
      ('🎙️', 'الطلب الصوتي', 'تكلم ونحن نجهز لك', const VoiceOrderScreen()),
      ('📒', 'دفتر الحساب', 'الآجل الموثق كشف حي', const LedgerScreen()),
      ('🧾', 'فواتيري', 'احفظ وشارك فواتيرك', const InvoicesScreen()),
      ('🍅', 'صورة الطازج', 'شوف جودة اليوم قبل ما تعتمد', const FreshPhotoScreen()),
    ];
    return ToolsUi.scaffold(
      title: '✨ ميزات غنيمة الذكية',
      actions: [IconButton(tooltip: 'قفل الحماية', icon: Icon(Icons.lock_rounded, color: AppColors.primary), onPressed: () => _lockDialog(context))],
      body: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.92),
        itemCount: items.length,
        itemBuilder: (c, i) {
          final (emoji, title, sub, screen) = items[i];
          return ToolsUi.card(
            onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => screen)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary.withValues(alpha: 0.14), AppColors.primaryDark.withValues(alpha: 0.08)]),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
              const Spacer(),
              Text(title, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              const SizedBox(height: 3),
              Text(sub, style: ToolsUi.sub),
            ]),
          );
        },
      ),
    );
  }
}