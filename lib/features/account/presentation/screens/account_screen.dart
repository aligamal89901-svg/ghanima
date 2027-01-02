import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/branch_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/child_lock.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_drawer_button.dart';
import '../../../cart/cart_controller.dart';
import '../../../favorites/favorite_controller.dart';
import '../../../favorites/presentation/screens/favorites_screen.dart';
import '../../../orders/orders_controller.dart';
import '../../../orders/presentation/screens/orders_screen.dart';
import '../../../quotes/quotes_controller.dart';
import '../../../quotes/presentation/screens/quotes_screen.dart';
import '../../../store_info/presentation/screens/store_info_screen.dart';
import 'about_app_screen.dart';
import 'help_support_screen.dart';
import 'preferences_screen.dart';
import '../../../../core/widgets/app_toast.dart';

class AccountScreen extends StatefulWidget {
  final FavoriteController favorites;
  final CartController cart;
  final OrdersController orders;

  AccountScreen({
    super.key,
    required this.favorites,
    required this.cart,
    required this.orders,
  });

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  String? _avatarPath;
  Uint8List? _avatarBytes;
  bool _signedIn = AuthService.signedIn;
  String? _who;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
    _loadIdentity();
  }

  Future<void> _loadIdentity() async {
    final user = await AuthService.restoreSession();
    if (!mounted) return;
    setState(() {
      _signedIn = user != null;
      _who = AuthService.displayNameOrNull;
    });
  }

  Future<void> _signIn() async {
    final ok = await AuthService.signInWithGoogle(context);
    if (!mounted || !ok) return;
    setState(() {
      _signedIn = AuthService.signedIn;
      _who = AuthService.displayNameOrNull;
    });
    AppToast.show(context, 'تم تسجيل الدخول ✓', kind: ToastKind.success);
  }

  Future<void> _signOut() async {
    await AuthService.signOut();
    if (!mounted) return;
    setState(() {
      _signedIn = false;
      _who = null;
    });
    AppToast.show(context, 'تم تسجيل الخروج', kind: ToastKind.info);
  }

  /// بطاقة الهوية: واضحة دائماً — إما حساب Google بالاسم والبريد، أو «ضيف».
  Widget _identityCard() {
    final email = AuthService.user?.email ?? '';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _signedIn
              ? [AppColors.primary, AppColors.primaryDark]
              : [AppColors.textSecondary.withValues(alpha: 0.85), AppColors.textSecondary],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _pickAvatar,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
                  ),
                  child: ClipOval(
                    child: _avatarBytes != null
                        ? Image.memory(_avatarBytes!, fit: BoxFit.cover, width: 64, height: 64)
                        : (_avatarPath != null
                            ? Image.file(File(_avatarPath!), fit: BoxFit.cover, width: 64, height: 64)
                            : Icon(
                                _signedIn ? Icons.person : Icons.person_outline,
                                color: Colors.white,
                                size: 30,
                              )),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _signedIn ? (_who ?? 'حسابي') : 'أنت الآن ضيف',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _signedIn
                          ? (email.isNotEmpty ? email : 'مسجّل الدخول بحساب Google')
                          : 'تصفّح وجهّز سلتك، والطلب والمفضلة تحتاج حساب Google',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12,
                        height: 1.4,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _pickAvatar,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.photo_camera_outlined, size: 18, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: _signedIn
                ? OutlinedButton.icon(
                    onPressed: _signOut,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('تسجيل الخروج'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : FilledButton.icon(
                    onPressed: _signIn,
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: const Text('تسجيل الدخول بحساب Google'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) {
      // الويب: الصورة تُحفظ كـ base64 (لا يوجد نظام ملفات ولا path_provider).
      final saved = prefs.getString('profile_avatar_b64');
      if (!mounted) return;
      Uint8List? bytes;
      if (saved != null) {
        try {
          bytes = base64Decode(saved);
        } catch (_) {
          bytes = null;
        }
      }
      setState(() => _avatarBytes = bytes);
      return;
    }
    final path = prefs.getString('profile_avatar_path');
    if (!mounted) return;
    setState(() => _avatarPath = (path != null && File(path).existsSync()) ? path : null);
  }

  Future<Uint8List> _cropSquare(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final src = frame.image;
    final side = src.width < src.height ? src.width : src.height;
    final sx = (src.width - side) / 2;
    final sy = (src.height - side) / 2;
    const out = 512;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
      src,
      ui.Rect.fromLTWH(sx.toDouble(), sy.toDouble(), side.toDouble(), side.toDouble()),
      ui.Rect.fromLTWH(0, 0, out.toDouble(), out.toDouble()),
      ui.Paint(),
    );
    final picture = recorder.endRecording();
    final img = await picture.toImage(out, out);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    try {
      final bytes = await _cropSquare(await picked.readAsBytes());
      final prefs = await SharedPreferences.getInstance();
      if (kIsWeb) {
        await prefs.setString('profile_avatar_b64', base64Encode(bytes));
        if (!mounted) return;
        setState(() => _avatarBytes = bytes);
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/profile_avatar.png');
        await file.writeAsBytes(bytes);
        await prefs.setString('profile_avatar_path', file.path);
        if (!mounted) return;
        setState(() => _avatarPath = file.path);
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(context, 'تعذر حفظ الصورة: $e', kind: ToastKind.error);
      }
    }
  }

  void _reorderLast() {
    final list = widget.orders.orders;
    if (list.isEmpty) {
      AppToast.show(context, 'لا يوجد طلب سابق لإعادة طلبه.', kind: ToastKind.error);
      return;
    }
    final last = list.first;
    for (final item in last.items) {
      widget.cart.addQuantity(item.product, item.quantity);
    }
    AppToast.show(context, 'تمت إضافة أصناف آخر طلب (${last.id}) إلى السلة.', kind: ToastKind.success);
  }

  Future<void> _resetTour() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('quotes_tour_seen_v1');
    await prefs.remove('quotes_tour_seen_v2');
    await prefs.remove('quotes_tour_seen_v3');
    if (!mounted) return;
    AppToast.show(context, 'ستظهر الجولة التعريفية عند فتح عروض الأسعار.', kind: ToastKind.info);
  }

  Future<void> _shareApp() async {
    await Share.share('جرّب تطبيق ${AppConstants.storeName} — ${AppConstants.storeTagline}', subject: AppConstants.storeName);
  }

  Future<void> _copySupportId() async {
    final id = await SupabaseService.supportDeviceId();
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    AppToast.show(context, 'تم نسخ معرّف الدعم: $id', kind: ToastKind.success);
  }

  Future<void> _childLock() async {
    final enabled = await ChildLock.isEnabled();
    if (!mounted) return;
    final supported = await ChildLock.deviceSupports();
    if (!mounted) return;
    if (!supported) {
      AppToast.show(context, 'قفل حماية الأطفال يستخدم بصمة الجوال أو رمز قفل الجهاز، ولا يعمل إلا من تطبيق الجوال.', kind: ToastKind.info);
      return;
    }
    final target = !enabled;
    final ok = await ChildLock.authenticate(
      context,
      reason: target ? 'تأكيد الهوية لتفعيل قفل حماية الأطفال' : 'تأكيد الهوية لإيقاف قفل حماية الأطفال',
    );
    if (!mounted) return;
    if (!ok) {
      AppToast.show(context, 'لم يتم التحقق — لم يتغير شيء.', kind: ToastKind.error);
      return;
    }
    await ChildLock.setEnabled(target);
    if (!mounted) return;
    AppToast.show(
      context,
      target
          ? 'فُعّل قفل حماية الأطفال — سيُطلب منك بصمة الجوال أو رمز الجهاز عند تأكيد أي طلب.'
          : 'أُوقف قفل حماية الأطفال.',
      kind: target ? ToastKind.success : ToastKind.info,
    );
  }

  Future<void> _clearData() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('مسح البيانات المحلية', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F))),
        content: Text(
          'سيتم حذف: المفضلة، الصورة الرمزية، العنوان المحفوظ، وذاكرة الجولة التعريفية من هذا الجهاز.\nلن تتأثر طلباتك لدى المتجر ولا عروض الأسعار المحفوظة سحابياً.\nلا يمكن التراجع.',
          style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary, height: 1.7),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text('مسح نهائي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F)))),
        ],
      ),
    );
    if (ok != true) return;
    widget.favorites.clear();
    final prefs = await SharedPreferences.getInstance();
    if (!kIsWeb) {
      final path = prefs.getString('profile_avatar_path');
      if (path != null) {
        final f = File(path);
        if (f.existsSync()) await f.delete();
      }
    }
    await prefs.remove('profile_avatar_path');
    await prefs.remove('profile_avatar_b64');
    await prefs.remove('saved_address_enabled');
    await prefs.remove('saved_address');
    await prefs.remove('quotes_tour_seen_v1');
    await prefs.remove('quotes_tour_seen_v2');
    await prefs.remove('quotes_tour_seen_v3');
    if (!mounted) return;
    setState(() {
      _avatarPath = null;
      _avatarBytes = null;
    });
    AppToast.show(context, 'تم مسح البيانات المحلية.', kind: ToastKind.success);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppDrawerButton(),
                  const SizedBox(width: 12),
                  Text('حسابي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                ],
              ),
              const SizedBox(height: 20),
              _identityCard(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ListenableBuilder(
                      listenable: widget.orders,
                      builder: (context, child) => _StatCard(
                        icon: Icons.receipt_long_outlined,
                        label: 'طلباتي',
                        value: '${widget.orders.count}',
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => OrdersScreen(orders: widget.orders))),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: widget.favorites,
                      builder: (context, child) => _StatCard(
                        icon: Icons.favorite_outline,
                        label: 'المفضلة',
                        value: '${widget.favorites.count}',
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => FavoritesScreen(favorites: widget.favorites, cart: widget.cart))),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: QuotesController.shared,
                      builder: (context, child) => _StatCard(
                        icon: Icons.request_quote_outlined,
                        label: 'عروضي',
                        value: '${QuotesController.shared.items.length}',
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => QuotesScreen(controller: QuotesController.shared))),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SectionTitle('الأمان'),
              _MenuTile(icon: Icons.fingerprint, label: 'قفل حماية الأطفال', note: 'بصمة الجوال أو رمز الجهاز عند تأكيد الطلب', onTap: _childLock),
              const SizedBox(height: 12),
              _SectionTitle('تخصيص التسوق'),
              _MenuTile(
                icon: Icons.tune,
                label: 'تخصيص التسوق',
                note: 'عنوان محفوظ والمساعد',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => PreferencesScreen())),
              ),
              const SizedBox(height: 12),
              _SectionTitle('أدوات'),
              _MenuTile(icon: Icons.replay, label: 'إعادة طلب آخر طلبية', note: 'يضيف أصنافه للسلة', onTap: _reorderLast),
              _MenuTile(icon: Icons.restart_alt, label: 'إعادة الجولة التعريفية', note: 'لشرح عروض الأسعار', onTap: _resetTour),
              _MenuTile(icon: Icons.share_outlined, label: 'مشاركة التطبيق', note: 'أرسله لمن تحب', onTap: _shareApp),
              _MenuTile(icon: Icons.badge_outlined, label: 'نسخ معرّف الدعم', note: 'لمراجعة فريق الدعم', onTap: _copySupportId),
              _MenuTile(icon: Icons.delete_sweep_outlined, label: 'مسح البيانات المحلية', note: 'بتحذير نهائي', onTap: _clearData),
              const SizedBox(height: 12),
              _SectionTitle('المظهر'),
              ListenableBuilder(
                listenable: ThemeController.instance,
                builder: (context, child) {
                  final mode = ThemeController.instance.mode;
                  final dark = ThemeController.instance.isDark;
                  final note = mode == ThemeMode.system
                      ? 'يتبع جهازك الآن — ${dark ? 'الوضع الليلي' : 'الوضع النهاري'}'
                      : (dark ? 'الوضع الليلي' : 'الوضع النهاري');

                  Widget option(ThemeMode value, String label, IconData icon) {
                    final selected = mode == value;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => ThemeController.instance.setMode(value),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.primary : AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: selected ? AppColors.primary : AppColors.divider),
                          ),
                          child: Column(
                            children: [
                              Icon(icon, size: 18, color: selected ? Colors.white : AppColors.textSecondary),
                              const SizedBox(height: 4),
                              Text(
                                label,
                                style: TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? Colors.white : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                              child: Icon(dark ? Icons.dark_mode : Icons.light_mode, size: 18, color: AppColors.primary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('المظهر', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                  const SizedBox(height: 2),
                                  Text(note, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            option(ThemeMode.light, 'نهاري', Icons.light_mode_outlined),
                            option(ThemeMode.dark, 'ليلي', Icons.dark_mode_outlined),
                            option(ThemeMode.system, 'اتباع النظام', Icons.brightness_auto_outlined),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              _SectionTitle('المتجر'),
              _MenuTile(icon: Icons.storefront_outlined, label: 'معلومات المتجر', note: BranchService.selected.displayName, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => StoreInfoScreen()))),
              _MenuTile(icon: Icons.help_outline, label: 'المساعدة والدعم', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => HelpSupportScreen()))),
              const SizedBox(height: 12),
              _SectionTitle('التطبيق'),
              _MenuTile(icon: Icons.info_outline, label: 'عن التطبيق', note: 'v${AppConstants.appVersion}', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AboutAppScreen()))),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
      child: Text(text, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  _StatCard({required this.icon, required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10.5, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? note;
  final VoidCallback? onTap;

  _MenuTile({required this.icon, required this.label, this.note, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
            if (note != null)
              Flexible(child: Text(note!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary))),
            const SizedBox(width: 6),
            Icon(Icons.chevron_left, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}