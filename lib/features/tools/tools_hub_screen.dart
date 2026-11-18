import 'package:flutter/material.dart';
import '../../core/services/child_lock.dart';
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
        title: const Text('🔒 رمز قفل الأطفال'),
        content: TextField(controller: ctrl, keyboardType: TextInputType.number, maxLength: 6, obscureText: true, decoration: const InputDecoration(hintText: 'اتركه فارغاً للتعطيل')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true) {
      if (ctrl.text.isEmpty) {
        await ChildLock.clear();
      } else {
        await ChildLock.setPin(ctrl.text);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final items = <(String, String, String, Widget)>[
      ('📋', 'قوائمي الجاهزة', 'مقاضي الأسبوع والعزيمة بضغطة', const ListsScreen()),
      ('📝', 'لصق قائمة ذكي', 'الصق من الواتساب ونجهزها', const PasteListScreen()),
      ('👨‍👩‍👧', 'سلة البيت المشتركة', 'العائلة تضيف وأنت تعتمد', const FamilyCartScreen()),
      ('🎙️', 'الطلب الصوتي', 'تكلم ونحن نجهز لك', const VoiceOrderScreen()),
      ('📒', 'دفتر الحساب', 'الآجل الموثق كشف حي', const LedgerScreen()),
      ('🧾', 'فواتيري', 'احفظ وشارك فواتيرك', const InvoicesScreen()),
      ('🍅', 'صورة الطازج', 'شوف جودة اليوم قبل ما تعتمد', const FreshPhotoScreen()),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('✨ ميزات غنيمة الذكية'), actions: [
        IconButton(tooltip: 'قفل الحماية', icon: const Icon(Icons.lock_rounded), onPressed: () => _lockDialog(context)),
      ]),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: 0.95),
        itemCount: items.length,
        itemBuilder: (c, i) {
          final (emoji, title, sub, screen) = items[i];
          return Material(
            elevation: 3, borderRadius: BorderRadius.circular(20), color: t.cardColor,
            child: InkWell(borderRadius: BorderRadius.circular(20), onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => screen)), child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: t.primaryColor.withOpacity(0.12), borderRadius: BorderRadius.circular(14)), child: Text(emoji, style: const TextStyle(fontSize: 24))),
                const Spacer(),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 4),
                Text(sub, style: TextStyle(fontSize: 11, color: t.hintColor, height: 1.4)),
              ]),
            )),
          );
        },
      ),
    );
  }
}