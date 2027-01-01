import 'package:flutter/material.dart';

import 'theme/app_theme.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lottie/lottie.dart';

class BranchInfo {
  String get shortName => name;
  String get displayName => id == 2 ? 'تموينات بحران' : 'تموينات غنيمة';
  final int id;
  final String name;
  final String logoUrl;
  final String address;
  final String phone;
  const BranchInfo(
    this.id,
    this.name, {
    this.logoUrl = '',
    this.address = '',
    this.phone = '',
  });
  factory BranchInfo.fromMap(Map<String, dynamic> m) => BranchInfo(
    (m['id'] as num?)?.toInt() ?? 1,
    (m['name'] ?? '').toString(),
    logoUrl: ((m['id'] as num?)?.toInt() ?? 1) == 2
        ? 'assets/images/bahrain_logo.jpg'
        : 'assets/images/store_logo.png',
    address: (m['address'] ?? '').toString(),
    phone: (m['phone'] ?? '').toString(),
  );
}

class BranchService {
  static int selectedId = 1;
  static List<BranchInfo> branches = const [
    BranchInfo(1, 'تموينات غنيمة', logoUrl: 'assets/images/store_logo.png'),
    BranchInfo(
      2,
      'تموينات بحران',
      address: 'العقاد بجانب مسجد البر بالعقاد',
      logoUrl: 'assets/images/bahrain_logo.jpg',
    ),
  ];
  static BranchInfo get selected => branches.firstWhere(
    (b) => b.id == selectedId,
    orElse: () => branches.first,
  );
  static String nameFor(int id) {
    if (id == 0) return 'الفرعان معاً';
    return branches
        .firstWhere((b) => b.id == id, orElse: () => BranchInfo(id, 'فرع $id'))
        .name;
  }

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      selectedId = prefs.getInt('selected_branch_id') ?? 1;
    } catch (_) {}
    try {
      final rows = await Supabase.instance.client
          .from('branches')
          .select()
          .eq('is_active', true)
          .order('id');
      final list = (rows as List)
          .map((e) => BranchInfo.fromMap(Map<String, dynamic>.from(e as Map)))
          .where((b) => b.name.isNotEmpty)
          .toList();
      if (list.isNotEmpty) branches = list;
      if (!branches.any((b) => b.id == selectedId)) {
        selectedId = branches.first.id;
      }
      ThemeController.instance.setBranch(selectedId);
    } catch (_) {}
  }

  static Future<void> select(int id) async {
    selectedId = id;
    ThemeController.instance.setBranch(id);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('selected_branch_id', id);
    } catch (_) {}
  }
}

class BranchPickerScreen extends StatefulWidget {
  final Widget next;
  final Future<void> Function(int branchId) onSelected;
  const BranchPickerScreen({
    super.key,
    required this.next,
    required this.onSelected,
  });
  @override
  State<BranchPickerScreen> createState() => _BranchPickerScreenState();
}

class _BranchPickerScreenState extends State<BranchPickerScreen> {
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    BranchService.load().then((_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _choose(BranchInfo b) async {
    await BranchService.select(b.id);
    await widget.onSelected(b.id);
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => widget.next));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Lottie.asset(
                  'assets/animations/Shopping_bag.json',
                  width: 190,
                  height: 190,
                  repeat: true,
                ),
                const SizedBox(height: 16),
                const Text(
                  'اختر أحد المحلين',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'لكل فرع منتجاته وعروضه وسلته الخاصة',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                if (_loading)
                  const Center(child: CircularProgressIndicator())
                else
                  ...BranchService.branches.map(
                    (b) => Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: b.id == BranchService.selectedId
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).dividerColor,
                          width: b.id == BranchService.selectedId ? 1.6 : 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        leading: b.logoUrl.isEmpty
                            ? const Icon(Icons.store, size: 36)
                            : Container(
                                width: 58,
                                height: 58,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(context).dividerColor,
                                  ),
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    b.logoUrl,
                                    width: 52,
                                    height: 52,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        const Icon(Icons.store, size: 30),
                                  ),
                                ),
                              ),
                        title: Text(
                          b.displayName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          [
                            if (b.address.isNotEmpty) b.address,
                            if (b.phone.isNotEmpty) b.phone,
                          ].join(' • '),
                        ),
                        trailing: Icon(
                          b.id == BranchService.selectedId
                              ? Icons.check_circle
                              : Icons.arrow_forward_ios,
                          size: b.id == BranchService.selectedId ? 24 : 16,
                          color: b.id == BranchService.selectedId
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        onTap: () => _choose(b),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BranchLoadingIndicator extends StatefulWidget { const BranchLoadingIndicator({super.key}); @override State<BranchLoadingIndicator> createState() => _BranchLoadingIndicatorState(); }
class _BranchLoadingIndicatorState extends State<BranchLoadingIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => AnimatedBuilder(animation: _c, builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [for (int i=0;i<3;i++) Container(margin: const EdgeInsets.symmetric(horizontal: 4), width: 12, height: 12 + 10 * (0.5 + 0.5 * (( _c.value * 3 - i) % 1)), decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.45 + 0.55 * (( _c.value * 3 - i) % 1)), borderRadius: BorderRadius.circular(99)))]));
}
