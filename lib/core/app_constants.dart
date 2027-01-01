import 'branch_service.dart';

class AppConstants {
  static String get storeName => 'حاضر';
  static const String appName = 'حاضر';
  static String get branchShortName => BranchService.selected.displayName;
  static String get storeTagline => BranchService.selected.displayName;
  // عملة واحدة فقط: الريال اليمني. لا يوجد تحويل ولا خيار سعودي.
  static const String currency = 'ريال';
  static double convert(num yer) => yer.toDouble();
  static String formatMoney(num yer) { final v = convert(yer); final t = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2); return '$t $currency'; }
  static String appVersion = '1.0.0';
}
