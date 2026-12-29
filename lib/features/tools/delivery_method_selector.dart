import 'package:flutter/material.dart';

class DeliveryMethod {
  static const driver = 'driver';
  static const storePickup = 'store_pickup';
  static const admin = 'admin';
  static const options = [
    (
      driver,
      'توصيل بمندوب',
      'يظهر الطلب في صفحة المندوبين',
      Icons.delivery_dining_rounded,
    ),
    (
      storePickup,
      'استلام من المتجر',
      'يظهر الطلب لدى الإدارة للاستلام من المتجر',
      Icons.storefront_rounded,
    ),
    (
      admin,
      'إرسال للإدارة',
      'يظهر الطلب في صفحة الإدارة فقط',
      Icons.admin_panel_settings_rounded,
    ),
  ];
  static String label(String? v) => switch (v) {
    storePickup => 'استلام من المتجر',
    admin => 'الإدارة',
    _ => 'مندوب',
  };
  static String encodeNote(String method, String? note) {
    final clean = (note ?? '').trim();
    return '[delivery:$method]${clean.isEmpty ? '' : ' $clean'}';
  }
}

class DeliveryMethodSelector extends StatelessWidget {
  final String? value;
  final ValueChanged<String> onChanged;
  const DeliveryMethodSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'اختر طريقة الإرسال',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final o in DeliveryMethod.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => onChanged(o.$1),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: value == o.$1
                      ? cs.primaryContainer
                      : cs.surfaceContainerHighest.withValues(alpha: .45),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: value == o.$1 ? cs.primary : cs.outlineVariant,
                    width: value == o.$1 ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(o.$4, color: cs.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.$2,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            o.$3,
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      value == o.$1
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: cs.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
