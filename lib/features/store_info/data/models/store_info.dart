import 'dart:convert';

import '../../../../core/branch_service.dart';

class StoreShift {
  final String label;
  final String openTime;
  final String closeTime;
  final String phone;
  final String? whatsapp;

  StoreShift({
    required this.label,
    required this.openTime,
    required this.closeTime,
    required this.phone,
    this.whatsapp,
  });

  factory StoreShift.fromJson(Map<String, dynamic> json) {
    return StoreShift(
      label: json['label'] ?? '',
      openTime: json['openTime'] ?? '',
      closeTime: json['closeTime'] ?? '',
      phone: json['phone'] ?? '',
      whatsapp: json['whatsapp'],
    );
  }
}

class StoreInfo {
  final String name;
  final String tagline;
  final String address;
  final String mapUrl;
  final String shopPhone;
  final String politeNote;
  final List<StoreShift> shifts;

  StoreInfo({
    required this.name,
    required this.tagline,
    required this.address,
    required this.mapUrl,
    required this.shopPhone,
    required this.politeNote,
    required this.shifts,
  });

  /// قيمة نصية آمنة: لو الحقل فاضي أو غير موجود نرجع للخطة البديلة.
  static String _text(dynamic value, String fallback) {
    final s = (value ?? '').toString().trim();
    return s.isEmpty ? fallback : s;
  }

  static BranchInfo _branch(int id) => BranchService.branches.firstWhere(
    (b) => b.id == id,
    orElse: () => BranchService.selected,
  );

  /// أرقام وأوقات كل فرع عند غيابها من قاعدة البيانات.
  /// أرقام غنيمة معروفة، وبحران لم تُضف أرقامه بعد — فلا نعرض أرقام غنيمة عنه.
  static List<StoreShift> defaultShiftsFor(int branchId) {
    if (branchId == 2) return const [];
    return [
      StoreShift(
        label: 'الفترة الصباحية',
        openTime: '7:20 ص',
        closeTime: '1:15 ظ',
        phone: '967776476721',
        whatsapp: '967776476721',
      ),
      StoreShift(
        label: 'الفترة المسائية',
        openTime: '3:30 ع',
        closeTime: '9:00 م',
        phone: '967770254502',
        whatsapp: '967770254502',
      ),
    ];
  }

  /// قراءة البيانات من صف قاعدة البيانات (مع خطة بديلة آمنة لكل فرع)
  factory StoreInfo.fromRow(Map<String, dynamic> row) {
    final branchId =
        (row['branch_id'] as num?)?.toInt() ?? BranchService.selectedId;
    final branch = _branch(branchId);

    List<StoreShift> parsedShifts = [];
    if (row['shifts'] != null) {
      try {
        final shiftsData = row['shifts'] is String
            ? jsonDecode(row['shifts'])
            : row['shifts'];
        if (shiftsData is List) {
          parsedShifts = shiftsData
              .whereType<Map>()
              .map((e) => StoreShift.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (e) {
        // في حال فشل تحليل JSON، نستخدم فترات الفرع الافتراضية
      }
    }

    // إذا لم توجد فترات في السحابة، نستخدم افتراضي هذا الفرع نفسه.
    if (parsedShifts.isEmpty) {
      parsedShifts = defaultShiftsFor(branchId);
    }

    // كل معلومات المتجر تجي من إعدادات الفرع، وأي حقل فاضي يرجع لبيانات الفرع نفسه.
    return StoreInfo(
      name: _text(row['name'], branch.displayName),
      tagline: _text(row['tagline'], 'كل ما تحتاجه في مكان واحد'),
      address: _text(row['address'], branch.address),
      mapUrl: _text(row['map_url'], ''),
      shopPhone: _text(row['shop_phone'], branch.phone),
      politeNote: _text(
        row['polite_note'],
        'يرجى عدم الإزعاج خارج أوقات العمل.',
      ),
      shifts: parsedShifts,
    );
  }

  /// بيانات الفرع الحالي الافتراضية (عند انقطاع الإنترنت أو نقص الإعدادات).
  static StoreInfo forBranch(int branchId) {
    final branch = _branch(branchId);
    return StoreInfo(
      name: branch.displayName,
      tagline: 'كل ما تحتاجه في مكان واحد',
      address: branch.address,
      mapUrl: '',
      shopPhone: branch.phone,
      politeNote: 'يرجى عدم الإزعاج خارج أوقات العمل.',
      shifts: defaultShiftsFor(branchId),
    );
  }

  static StoreInfo get current => forBranch(BranchService.selectedId);
}
