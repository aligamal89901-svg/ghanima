import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

final GlobalKey<ScaffoldState> shellScaffoldKey = GlobalKey<ScaffoldState>();

/// زر القائمة الجانبية. صار جزءاً من رأس الشاشة نفسه (لا طبقة عائمة فوقها)
/// حتى ينزل مع الهيدر ولا يغطي زر السلة.
class AppDrawerButton extends StatelessWidget {
  /// على خلفية ملوّنة (بانر) نستخدم اللون الأبيض.
  final bool light;
  final double size;

  const AppDrawerButton({super.key, this.light = false, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'القائمة',
      child: Material(
        color: light ? Colors.white.withValues(alpha: 0.18) : AppColors.surface,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () => shellScaffoldKey.currentState?.openEndDrawer(),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: light ? Colors.white.withValues(alpha: 0.35) : AppColors.divider,
              ),
            ),
            child: Icon(
              Icons.menu_rounded,
              size: size * 0.52,
              color: light ? Colors.white : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}
