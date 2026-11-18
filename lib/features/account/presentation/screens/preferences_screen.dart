import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/ai_bridge.dart';
import '../../../../core/theme/app_theme.dart';

class PreferencesScreen extends StatefulWidget {
  PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  final TextEditingController _address = TextEditingController();
  bool _enabled = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    AiBridge.loadMode();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _enabled = prefs.getBool('saved_address_enabled') ?? false;
      _address.text = prefs.getString('saved_address') ?? '';
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('saved_address_enabled', _enabled);
    await prefs.setString('saved_address', _address.text.trim());
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم حفظ تفضيلات التسوق', style: TextStyle(fontFamily: AppTextStyles.fontFamily))),
    );
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('تخصيص التسوق', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _enabled ? AppColors.primary : AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                            child: Icon(Icons.home_outlined, size: 20, color: AppColors.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('عنوان محفوظ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                                const SizedBox(height: 2),
                                Text('عند التفعيل يُعبّأ عنوانك تلقائياً في إتمام الطلب.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, color: AppColors.textSecondary, height: 1.5)),
                              ],
                            ),
                          ),
                          Switch(
                            value: _enabled,
                            activeThumbColor: AppColors.primary,
                            onChanged: (v) => setState(() => _enabled = v),
                          ),
                        ],
                      ),
                      if (_enabled) ...[
                        const SizedBox(height: 14),
                        TextField(
                          controller: _address,
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText: 'مثال: بجوار المسجد، الطابق الثاني',
                            hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary),
                            filled: true,
                            fillColor: AppColors.background,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.divider)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.primary)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ListenableBuilder(
                  listenable: AiBridge.mode,
                  builder: (context, _) => Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AiBridge.mode.value == 'float' ? AppColors.primary : AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                          child: Icon(Icons.auto_awesome_rounded, size: 20, color: AppColors.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('زر مساعد عائم إضافي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                              const SizedBox(height: 2),
                              Text('الأساسي يبقى في منتصف الشريط السفلي. هذا خيار إضافي لمن يحب الوصول السريع.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, color: AppColors.textSecondary, height: 1.5)),
                            ],
                          ),
                        ),
                        Switch(
                          value: AiBridge.mode.value == 'float',
                          activeThumbColor: AppColors.primary,
                          onChanged: (v) => AiBridge.setMode(v ? 'float' : 'nav'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _saving ? null : _save,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: _saving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('حفظ التفضيلات', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              ],
            ),
    );
  }
}