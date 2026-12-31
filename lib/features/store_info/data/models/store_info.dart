import '../../../core/branch_service.dart';
import 'dart:convert';
import '../../../../core/app_constants.dart';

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

    return StoreInfo(
      name: row['name'] ?? current.name,
      tagline: row['tagline'] ?? current.tagline,
      address: row['address'] ?? current.address,
      mapUrl: row['map_url'] ?? current.mapUrl,
      shopPhone: row['shop_phone'] ?? current.shopPhone,
      politeNote: row['polite_note'] ?? current.politeNote,
      shifts: parsedShifts,
    );
  }

  /// البيانات الافتراضية (تُستخدم كخطة بديلة عند انقطاع الإنترنت)
  static StoreInfo current = StoreInfo(
    name: AppConstants.storeName,
    tagline: 'كل اللي تحتاجه، أقرب لك.',
    address: BranchService.currentBranchId == 2 ? 'العقاد - بجانب مسجد البر' : 'القطن - الشارع العام',
    mapUrl: 'https://maps.app.goo.gl/fzFHnoFKUYU21r6F9',
    shopPhone: '967776085405',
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
