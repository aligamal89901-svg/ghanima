import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../features/cart/cart_controller.dart';
import '../theme/app_theme.dart';

class FloatingTab {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  FloatingTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class FloatingBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;
  final CartController cart;
  final VoidCallback onAiTap;
  final VoidCallback? onCartLongPress;

  static List<FloatingTab> tabs = [
    FloatingTab(icon: Icons.home_outlined, activeIcon: Icons.home, label: 'الرئيسية'),
    FloatingTab(icon: Icons.local_offer_outlined, activeIcon: Icons.local_offer, label: 'العروض'),
    FloatingTab(icon: Icons.shopping_cart_outlined, activeIcon: Icons.shopping_cart, label: 'السلة'),
    FloatingTab(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: 'طلباتي'),
    FloatingTab(icon: Icons.request_quote_outlined, activeIcon: Icons.request_quote, label: 'عرض سعر'),
    FloatingTab(icon: Icons.person_outline, activeIcon: Icons.person, label: 'الحساب'),
  ];

  FloatingBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onTap,
    required this.cart,
    required this.onAiTap,
    this.onCartLongPress,
  });

  int _slotOf(int index) => index < 3 ? index : index + 1;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 8, 14, 12),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 24, offset: Offset(0, 8)),
            ],
            border: Border.all(color: AppColors.divider),
          ),
          padding: EdgeInsets.all(6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final slotWidth = constraints.maxWidth / 7;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedPositioned(
                    duration: Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    top: 0,
                    bottom: 0,
                    left: slotWidth * _slotOf(selectedIndex),
                    width: slotWidth,
                    child: Container(
                      margin: EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (int i = 0; i < 3; i++)
                        _NavItem(
                          tab: tabs[i],
                          isSelected: selectedIndex == i,
                          showBadge: i == 2 && cart.totalCount > 0,
                          badgeCount: cart.totalCount,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onTap(i);
                          },
                          onLongPress: i == 2 ? onCartLongPress : null,
                        ),
                      SizedBox(
                        width: slotWidth,
                        child: Center(
                          child: Transform.translate(
                            offset: Offset(0, -10),
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.mediumImpact();
                                onAiTap();
                              },
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.surface, width: 3),
                                  boxShadow: [
                                    BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 12, offset: Offset(0, 4)),
                                  ],
                                ),
                                child: Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 21),
                              ),
                            ),
                          ),
                        ),
                      ),
                      for (int i = 3; i < 6; i++)
                        _NavItem(
                          tab: tabs[i],
                          isSelected: selectedIndex == i,
                          showBadge: false,
                          badgeCount: 0,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onTap(i);
                          },
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final FloatingTab tab;
  final bool isSelected;
  final bool showBadge;
  final int badgeCount;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _NavItem({
    required this.tab,
    required this.isSelected,
    required this.showBadge,
    required this.badgeCount,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedSwitcher(
                  duration: Duration(milliseconds: 220),
                  transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                  child: Icon(
                    isSelected ? tab.activeIcon : tab.icon,
                    key: ValueKey(isSelected),
                    size: 21,
                    color: isSelected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
                if (showBadge)
                  Positioned.directional(
                    textDirection: Directionality.of(context),
                    top: -6,
                    end: -10,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                      constraints: BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        '$badgeCount',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: Duration(milliseconds: 220),
              style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 9.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
              child: Text(tab.label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}