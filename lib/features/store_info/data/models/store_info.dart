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

  /// قراءة البيانات من صف قاعدة البيانات (مع خطة بديلة آمنة)
  factory StoreInfo.fromRow(Map<String, dynamic> row) {
    List<StoreShift> parsedShifts = [];
    if (row['shifts'] != null) {
      try {
        final shiftsData = row['shifts'] is String
            ? jsonDecode(row['shifts'])
            : row['shifts'];
        if (shiftsData is List) {
          parsedShifts = shiftsData.map((e) => StoreShift.fromJson(e)).toList();
        }
      } catch (e) {
        // في حال فشل تحليل JSON، نستخدم الفترات الافتراضية
      }
    }

    // إذا لم توجد فترات في السحابة، نستخدم الافتراضية
    if (parsedShifts.isEmpty) {
      parsedShifts = current.shifts;
    }

    // كل معلومات المتجر تجي من إعدادات الفرع، وأي حقل فاضي يرجع لبيانات الفرع نفسه.
    return StoreInfo(
      name: _text(row['name'], BranchService.selected.displayName),
      tagline: _text(row['tagline'], 'كل ما تحتاجه في مكان واحد'),
      address: _text(row['address'], BranchService.selected.address),
      mapUrl: _text(row['map_url'], ''),
      shopPhone: _text(row['shop_phone'], BranchService.selected.phone),
      politeNote: _text(row['polite_note'], 'يرجى عدم الإزعاج خارج أوقات العمل.'),
      shifts: parsedShifts,
    );
  }

  /// البيانات الافتراضية (تُستخدم كخطة بديلة عند انقطاع الإنترنت أو نقص الإعدادات)
  static StoreInfo get current => StoreInfo(
    name: BranchService.selected.displayName,
    tagline: 'كل ما تحتاجه في مكان واحد',
    address: BranchService.selected.address,
    mapUrl: '',
    shopPhone: BranchService.selected.phone,
    politeNote: 'يرجى عدم الإزعاج خارج أوقات العمل.',
    shifts: [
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
    ],
  );
}
