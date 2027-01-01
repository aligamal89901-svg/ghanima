import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

final GlobalKey<ScaffoldState> shellScaffoldKey = GlobalKey<ScaffoldState>();

/// زر القائمة الجانبية. صار جزءاً من رأس الشاشة نفسه (لا طبقة عائمة فوقها)
/// حتى ينزل مع الهيدر ولا يغطي زر السلة.
class AppDrawerButton extends StatelessWidget {
  /// على خلفية ملوّنة (بانر) نستخدم اللون الأبيض.
  final bool light;
  final double size;

  /// شكل دائري بدل المربّع ذي الحواف.
  final bool circle;

  const AppDrawerButton({
    super.key,
    this.light = false,
    this.size = 40,
    this.circle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'القائمة',
      child: Material(
        color: light ? Colors.white.withValues(alpha: 0.18) : AppColors.surface,
        shape: circle ? const CircleBorder() : null,
        borderRadius: circle ? null : BorderRadius.circular(13),
        child: InkWell(
          customBorder: circle ? const CircleBorder() : null,
          borderRadius: circle ? null : BorderRadius.circular(13),
          onTap: () => shellScaffoldKey.currentState?.openEndDrawer(),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: circle ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: circle ? null : BorderRadius.circular(13),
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
