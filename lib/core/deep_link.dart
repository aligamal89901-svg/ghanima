import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../features/home/data/models/category.dart';
import '../features/home/presentation/screens/product_details_screen.dart';
import 'branch_service.dart';
import 'services/ai_bridge.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';

/// روابط المنتجات: كل منتج له رابط واحد يُشارك، ويفتح المنتج مباشرة في
/// المتصفح، أو داخل التطبيق على الجوال لو كان مثبتاً.
///
/// شكل الرابط: `https://aligamal89901-svg.github.io/ghanima/?p=<id>&b=<branch>`
class DeepLink {
  static const String webBase = 'https://aligamal89901-svg.github.io/ghanima/';

  /// المنتج المطلوب فتحه بعد الدخول، والمحل الذي ينتمي إليه.
  static String? productId;
  static int? branchId;

  static bool get hasProduct => (productId ?? '').isNotEmpty;

  static String productUrl({required String id, int? branch}) {
    final b = branch ?? BranchService.selectedId;
    return '$webBase?p=${Uri.encodeQueryComponent(id)}&b=$b';
  }

  /// يقرأ الرابط ويحتفظ بالمنتج المطلوب. يرجع true لو كان رابط منتج.
  static bool capture(Uri? uri) {
    if (uri == null) return false;
    String? id = uri.queryParameters['p'] ?? uri.queryParameters['product'];
    // دعم شكل المسار أيضاً: /ghanima/product/<id>
    if ((id ?? '').isEmpty) {
      final segs = uri.pathSegments;
      final at = segs.indexOf('product');
      if (at >= 0 && at + 1 < segs.length) id = segs[at + 1];
    }
    if ((id ?? '').trim().isEmpty) return false;
    productId = id!.trim();
    final b = int.tryParse(uri.queryParameters['b'] ?? '');
    branchId = (b != null && b > 0) ? b : null;
    return true;
  }

  /// على الويب الرابط موجود في عنوان الصفحة نفسها.
  static bool captureFromAddressBar() {
    if (!kIsWeb) return false;
    return capture(Uri.base);
  }

  static void clear() {
    productId = null;
    branchId = null;
  }

  /// يبدّل إلى محل الرابط قبل فتح المنتج.
  static Future<void> applyBranch() async {
    final b = branchId;
    if (b == null || b == BranchService.selectedId) return;
    try {
      await BranchService.select(b);
      AiBridge.cart.switchBranch(b);
      await SupabaseService.switchToBranch(b);
    } catch (_) {}
  }

  /// يفتح المنتج المطلوب إن وُجد رابط معلّق، بعد أن يصبح التطبيق جاهزاً.
  static Future<void> openPending() async {
    final id = productId;
    if (id == null || id.isEmpty) return;
    productId = null;
    final product = await SupabaseService.productById(id);
    if (product == null) return;
    final nav = AiBridge.navKey.currentState;
    if (nav == null) return;
    final category = Category(
      id: product.categoryId,
      name: product.categoryId,
      icon: Icons.category_outlined,
      color: AppColors.primary.withValues(alpha: 0.08),
    );
    nav.push(
      MaterialPageRoute(
        builder: (_) => ProductDetailsScreen(
          product: product,
          category: category,
          cart: AiBridge.cart,
          favorites: AiBridge.favorites,
        ),
      ),
    );
  }
}
