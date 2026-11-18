import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/services/child_lock.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../cart/cart_controller.dart';
import '../../../favorites/favorite_controller.dart';
import '../../../favorites/presentation/screens/favorites_screen.dart';
import '../../../orders/orders_controller.dart';
import '../../../orders/presentation/screens/orders_screen.dart';
import '../../../quotes/quotes_controller.dart';
import '../../../quotes/presentation/screens/quotes_screen.dart';
import '../../../store_info/presentation/screens/store_info_screen.dart';
import '../../../tools/lists_screen.dart';
import '../../../tools/paste_list_screen.dart';
import '../../../tools/family_cart_screen.dart';
import '../../../tools/voice_order_screen.dart';
import '../../../tools/ledger_screen.dart';
import '../../../tools/invoices_screen.dart';
import '../../../tools/fresh_photo_screen.dart';
import 'about_app_screen.dart';
import 'help_support_screen.dart';
import 'preferences_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _loadAvatar();
  }

  Future<void> _loadAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('profile_avatar_path');
    if (!mounted) return;
    setState(() => _avatarPath = (path != null && File(path).existsSync()) ? path : null);
  }

  Future<String> _cropSquare(Uint8List bytes) async {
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
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/profile_avatar.png');
    await file.writeAsBytes(data!.buffer.asUint8List());
    return file.path;
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    try {
      final path = await _cropSquare(await picked.readAsBytes());
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_avatar_path', path);
      if (!mounted) return;
      setState(() => _avatarPath = path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر حفظ الصورة: $e', style: TextStyle(fontFamily: AppTextStyles.fontFamily))));
      }
    }
  }

  void _reorderLast() {
    final list = widget.orders.orders;
    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('لا يوجد طلب سابق لإعادة طلبه.', style: TextStyle(fontFamily: AppTextStyles.fontFamily))));
      return;
    }
    final last = list.first;
    for (final item in last.items) {
      widget.cart.addQuantity(item.product, item.quantity);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تمت إضافة أصناف آخر طلب (${last.id}) إلى السلة.', style: TextStyle(fontFamily: AppTextStyles.fontFamily))),
    );
  }

  Future<void> _resetTour() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('quotes_tour_seen_v1');
    await prefs.remove('quotes_tour_seen_v2');
    await prefs.remove('quotes_tour_seen_v3');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ستظهر الجولة التعريفية عند فتح عروض الأسعار.', style: TextStyle(fontFamily: AppTextStyles.fontFamily))));
  }

  Future<void> _shareApp() async {
    await Share.share('جرّب تطبيق ${AppConstants.storeName} — ${AppConstants.storeTagline}', subject: AppConstants.storeName);
  }

  Future<void> _copySupportId() async {
    final id = await SupabaseService.supportDeviceId();
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم نسخ معرّف الدعم: $id', style: TextStyle(fontFamily: AppTextStyles.fontFamily))));
  }

  Future<void> _childLock() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('قفل حماية الأطفال', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: TextField(controller: ctrl, keyboardType: TextInputType.number, maxLength: 6, obscureText: true, style: TextStyle(fontFamily: AppTextStyles.fontFamily), decoration: InputDecoration(hintText: 'رمز جديد — اتركه فارغاً للتعطيل', hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary))),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text('إلغاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text('حفظ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary))),
        ],
      ),
    );
    if (ok != true) return;
    if (ctrl.text.isEmpty) {
      await ChildLock.clear();
    } else {
      await ChildLock.setPin(ctrl.text);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم حفظ إعداد القفل.', style: TextStyle(fontFamily: AppTextStyles.fontFamily))));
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
    final path = prefs.getString('profile_avatar_path');
    if (path != null) {
      final f = File(path);
      if (f.existsSync()) await f.delete();
    }
    await prefs.remove('profile_avatar_path');
    await prefs.remove('saved_address_enabled');
    await prefs.remove('saved_address');
    await prefs.remove('quotes_tour_seen_v1');
    await prefs.remove('quotes_tour_seen_v2');
    await prefs.remove('quotes_tour_seen_v3');
    if (!mounted) return;
    setState(() => _avatarPath = null);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم مسح البيانات المحلية.', style: TextStyle(fontFamily: AppTextStyles.fontFamily))));
  }

  void _toggleDark() {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(box.size.center(Offset.zero));
    ThemeController.instance.toggleWithReveal(context, origin: origin);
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
              Text('حسابي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Row(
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
                          child: _avatarPath != null
                              ? Image.file(File(_avatarPath!), fit: BoxFit.cover, width: 64, height: 64)
                              : const Icon(Icons.person_outline, color: Colors.white, size: 30),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('مرحبًا بك في ضيافتنا', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                          const SizedBox(height: 4),
                          Text('تسوّق كضيف · اضغط الصورة لتخصيصها', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white.withValues(alpha: 0.75))),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _pickAvatar,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.photo_camera_outlined, size: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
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
              _SectionTitle('ميزات غنيمة'),
              _MenuTile(icon: Icons.list_alt, label: 'قوائمي الجاهزة', note: 'مقاضي الأسبوع بضغطة', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const ListsScreen()))),
              _MenuTile(icon: Icons.content_paste_go, label: 'لصق قائمة ذكي', note: 'من الواتساب للسلة', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const PasteListScreen()))),
              _MenuTile(icon: Icons.family_restroom, label: 'سلة البيت المشتركة', note: 'العائلة تضيف وأنت تعتمد', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const FamilyCartScreen()))),
              _MenuTile(icon: Icons.mic_none, label: 'الطلب الصوتي', note: 'تكلم ونحن نجهز', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const VoiceOrderScreen()))),
              _MenuTile(icon: Icons.account_balance_wallet_outlined, label: 'دفتر الحساب', note: 'الآجل الموثق', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const LedgerScreen()))),
              _MenuTile(icon: Icons.receipt_long_outlined, label: 'فواتيري', note: 'احفظ وشارك', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const InvoicesScreen()))),
              _MenuTile(icon: Icons.photo_camera_outlined, label: 'صورة الطازج', note: 'جودة اليوم قبل الاعتماد', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const FreshPhotoScreen()))),
              _MenuTile(icon: Icons.lock_outline, label: 'قفل حماية الأطفال', note: 'رمز عند تأكيد الطلب', onTap: _childLock),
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
                  final dark = ThemeController.instance.isDark;
                  return GestureDetector(
                    onTap: _toggleDark,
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
                            child: Icon(dark ? Icons.dark_mode : Icons.light_mode, size: 18, color: AppColors.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('الوضع الليلي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                const SizedBox(height: 2),
                                Text(dark ? 'مفعّل — مريح للعين ليلاً' : 'معطّل — المظهر النهاري', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          Switch(value: dark, activeThumbColor: AppColors.primary, onChanged: (_) => _toggleDark()),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              _SectionTitle('المتجر'),
              _MenuTile(icon: Icons.storefront_outlined, label: 'معلومات المتجر', note: 'القطن', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => StoreInfoScreen()))),
              _MenuTile(icon: Icons.language_outlined, label: 'اللغة', note: 'العربية'),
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