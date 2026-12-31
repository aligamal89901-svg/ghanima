import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/app_constants.dart';
import '../../../../core/services/session_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/branch_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/widgets/shell_screen.dart';
import '../../../cart/cart_controller.dart';
import '../../../drivers/drivers_controller.dart';
import '../../../favorites/favorite_controller.dart';

class AuthScreen extends StatefulWidget {
  final CartController cart;
  final FavoriteController favorites;
  final DriversController drivers;

  AuthScreen({
    super.key,
    required this.cart,
    required this.favorites,
    required this.drivers,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _name = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _onGooglePressed() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Text(
            'تسجيل الدخول عبر Google غير متوفر حاليًا. يمكنك المتابعة كضيف.',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              color: Colors.white,
            ),
          ),
        ),
      );
  }

  void _onGuestPressed() {
    if (_busy) return;
    final name = _name.text.trim();
    if (name.isNotEmpty) SessionService.savedCustomerName = name;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => ShellScreen(
          cart: widget.cart,
          favorites: widget.favorites,
          drivers: widget.drivers,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            Icons.storefront_rounded,
                            size: 34,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(BranchService.selectedId == 2 ? '\u0623\u0647\u0644\u0627\u064b \u0628\u0643 \u0641\u064a \u062a\u0645\u0648\u064a\u0646\u0627\u062a\u0020\u0628\u062d\u0631\u0627\u0646' : '\u0623\u0647\u0644\u0627\u064b \u0628\u0643 \u0641\u064a \u062a\u0645\u0648\u064a\u0646\u0627\u062a\u0020\u063a\u0646\u064a\u0645\u0629',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '\u0633\u062c\u0651\u0644 \u062f\u062e\u0648\u0644\u0643 \u0644\u0644\u0645\u062a\u0627\u0628\u0639\u0629 \u0648\u0627\u0644\u062a\u0633\u0648\u0642 \u0628\u0633\u0647\u0648\u0644\u0629',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.divider),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '\u0627\u0644\u0627\u0633\u0645',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _name,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _onGuestPressed(),
                          decoration: InputDecoration(
                            hintText:
                                '\u0645\u062b\u0627\u0644: \u0623\u0628\u0648 \u0641\u0647\u062f',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                            prefixIcon: Icon(
                              Icons.person_outline_rounded,
                              size: 20,
                              color: AppColors.textSecondary,
                            ),
                            filled: true,
                            fillColor: AppColors.background,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: AppColors.divider),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: AppColors.divider),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: AppColors.primary,
                                width: 1.6,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: _busy ? null : _onGuestPressed,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _busy
                                ? '\u062c\u0627\u0631\u064d \u0627\u0644\u062f\u062e\u0648\u0644...'
                                : '\u0645\u062a\u0627\u0628\u0639\u0629 \u0643\u0636\u064a\u0641',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '\u0628\u062f\u0648\u0646 \u062a\u0633\u062c\u064a\u0644 \u062f\u062e\u0648\u0644',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              child: Text(
                                '\u0623\u0648',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _onGooglePressed,
                          icon: SvgPicture.asset('assets/images/google_g.svg', width: 22, height: 22),
                          label: Text(
                            '\u062a\u0633\u062c\u064a\u0644 \u0627\u0644\u062f\u062e\u0648\u0644 \u0628\u062d\u0633\u0627\u0628 Google',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            side: BorderSide(color: AppColors.divider),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _feature(
                        Icons.local_shipping_outlined,
                        '\u062a\u0648\u0635\u064a\u0644 \u0633\u0631\u064a\u0639',
                      ),
                      _feature(
                        Icons.verified_outlined,
                        '\u062c\u0648\u062f\u0629 \u0645\u0636\u0645\u0648\u0646\u0629',
                      ),
                      _feature(
                        Icons.support_agent_outlined,
                        '\u062f\u0639\u0645 \u0645\u062a\u0648\u0627\u0635\u0644',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _feature(IconData icon, String label) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text('تخطي كضيف')),
              TextButton(onPressed: () => showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('سياسة الخصوصية'), content: const SingleChildScrollView(child: Text('نستخدم بياناتك فقط لإتمام طلباتك والتواصل معك بشأنها، ولا نشاركها مع أطراف أخرى إلا بما يلزم لتنفيذ الطلب أو يفرضه القانون. يمكنك طلب حذف بياناتك بالتواصل مع المتجر.')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))])), child: const Text('سياسة الخصوصية')),
              ],
      ),
    );
  }
}
