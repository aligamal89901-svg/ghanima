import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class ToolsUi {
  static TextStyle get title => TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary);
  static TextStyle get body => TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textPrimary, height: 1.6);
  static TextStyle get sub => TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, color: AppColors.textSecondary, height: 1.5);
  static TextStyle get price => TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary);

  static Widget scaffold({
    required String title,
    required Widget body,
    List<Widget>? actions,
    Widget? floating,
  }) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(title, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        actions: actions,
      ),
      body: body,
      floatingActionButton: floating,
    );
  }

  static Widget card({required Widget child, VoidCallback? onTap, Color? tint}) {
    final box = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tint ?? AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: child,
    );
    return onTap == null ? box : GestureDetector(onTap: onTap, child: box);
  }

  static Widget iconTile(IconData icon, {double size = 38, IconData? badge}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, size: size * 0.5, color: AppColors.primary),
    );
  }

  static Widget primaryButton({
    required String label,
    VoidCallback? onTap,
    bool busy = false,
    IconData? icon,
  }) {
    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: busy ? [AppColors.textSecondary, AppColors.textSecondary] : [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: busy
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 18, color: Colors.white), const SizedBox(width: 8)],
                  Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                ],
              ),
      ),
    );
  }

  static Widget ghostButton({required String label, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary),
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
      ),
    );
  }

  static Widget empty(String emoji, String title, String sub) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 36))),
            ),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: ToolsUi.title),
            const SizedBox(height: 6),
            Text(sub, textAlign: TextAlign.center, style: ToolsUi.sub),
          ],
        ),
      ),
    );
  }

  static Widget searchField({required TextEditingController controller, required ValueChanged<String> onChanged, String hint = 'ابحث...'}) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
        prefixIcon: Icon(Icons.search, color: AppColors.textSecondary, size: 22),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.divider)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary)),
      ),
    );
  }

  static void toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(milliseconds: 1600),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(msg, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white))),
          ],
        ),
      ));
  }
}