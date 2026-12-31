import 'package:flutter/material.dart';

import 'delivery_method_selector.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/ai_bridge.dart';
import '../../core/services/feature_service.dart';
import '../../core/services/supabase_service.dart';
import 'tools_theme.dart';

class FreshPhotoScreen extends StatefulWidget {
  const FreshPhotoScreen({super.key});
  @override
  State<FreshPhotoScreen> createState() => _FreshPhotoScreenState();
}

class _FreshPhotoScreenState extends State<FreshPhotoScreen> {
  List<Map<String, dynamic>> _reqs = [];
  List<Map<String, dynamic>> _drivers = [];
  String? _driverId;
  String? _method;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    _loadDrivers();
  }

  Future<void> _loadDrivers() async {
    try {
      final d = await FeatureService.voiceDrivers();
      if (mounted) setState(() => _drivers = d);
    } catch (_) {}
  }

  Future<void> _load() async {
    final r = await FeatureService.myFresh();
    if (mounted) {
      setState(() {
        _reqs = r;
        _loading = false;
      });
    }
  }

  Future<void> _request(BuildContext ctx, String id, String name) async {
    final messenger = ScaffoldMessenger.of(ctx);
    await FeatureService.requestFresh(
      id,
      name,
      driverId: _driverId,
      method: _method ?? DeliveryMethod.admin,
    );
    await _load();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(milliseconds: 1600),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _driverId == null
                    ? 'طلب الصورة أُرسل للمتجر'
                    : 'طلب الصورة أُرسل للمندوب المختار',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _preview(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: InteractiveViewer(
            child: Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Padding(
                padding: EdgeInsets.all(32),
                child: Icon(Icons.broken_image_outlined, size: 48),
              ),
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : const Padding(
                      padding: EdgeInsets.all(48),
                      child: CircularProgressIndicator(),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String id, String name) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ToolsUi.card(
        child: Row(
          children: [
            ToolsUi.iconTile(Icons.eco_rounded),
            const SizedBox(width: 12),
            Expanded(child: Text(name, style: ToolsUi.body)),
            GestureDetector(
              onTap: () => _request(context, id, name),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'اطلب صورة',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = AiBridge.cart.items;
    final produce = SupabaseService.cachedProducts
        .where(
          (p) =>
              p.name.contains('خضار') ||
              p.name.contains('فواكه') ||
              p.name.contains('طماط') ||
              p.name.contains('موز') ||
              p.name.contains('تفاح'),
        )
        .toList();
    return ToolsUi.scaffold(
      title: 'صورة الطازج',
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                ToolsUi.card(
                  child: Text(
                    'شوف جودة الصنف اليوم قبل ما تعتمد طلبك: اطلب صورة حقيقية من كاميرا المجهز لأي منتج — خصوصاً منتجات سلتك الحالية.',
                    style: ToolsUi.body,
                  ),
                ),
                const SizedBox(height: 12),
                ToolsUi.card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مين يصوّر لك؟', style: ToolsUi.title),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text(
                              'المتجر',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 12,
                                color: _driverId == null
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                            selected: _driverId == null,
                            selectedColor: AppColors.primary,
                            onSelected: (_) => setState(() => _driverId = null),
                          ),
                          for (final d in _drivers)
                            ChoiceChip(
                              label: Text(
                                d['name'] as String,
                                style: TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 12,
                                  color: _driverId == d['id']
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                              selected: _driverId == d['id'],
                              selectedColor: AppColors.primary,
                              onSelected: (_) =>
                                  setState(() => _driverId = d['id'] as String),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                DeliveryMethodSelector(
                  value: _method,
                  onChanged: (v) {
                    setState(() {
                      _method = v;
                    });
                  },
                ),
                const SizedBox(height: 12),
                if (cartItems.isNotEmpty) ...[
                  Text('منتجات سلتي الحالية', style: ToolsUi.title),
                  const SizedBox(height: 8),
                  for (final ci in cartItems)
                    _row(context, ci.product.id, ci.product.name),
                  const SizedBox(height: 8),
                ],
                Text('الفواكه والخضار المتوفرة', style: ToolsUi.title),
                const SizedBox(height: 8),
                for (final p
                    in (produce.isEmpty
                        ? SupabaseService.cachedProducts.take(8).toList()
                        : produce))
                  _row(context, p.id, p.name),
                const SizedBox(height: 8),
                Text('طلباتي السابقة', style: ToolsUi.title),
                const SizedBox(height: 8),
                for (final r in _reqs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ToolsUi.card(
                      child: Row(
                        children: [
                          ToolsUi.iconTile(Icons.photo_camera_rounded),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r['product_name'] as String,
                                  style: ToolsUi.body,
                                ),
                                Text(
                                  r['status'] == 'done'
                                      ? 'وصلت الصورة'
                                      : 'بانتظار المجهز...',
                                  style: ToolsUi.sub,
                                ),
                              ],
                            ),
                          ),
                          r['image_url'] != null
                              ? IconButton(
                                  icon: Icon(
                                    Icons.image_rounded,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () => _preview(
                                    context,
                                    r['image_url'] as String,
                                  ),
                                )
                              : SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
