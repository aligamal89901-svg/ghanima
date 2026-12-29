import 'branch_service.dart';

class AppConstants {
  static String get storeName => BranchService.selected.displayName;
  static const String appName = 'حاضر';
  static String get branchShortName => BranchService.selected.displayName;
  static String get storeTagline => BranchService.selected.displayName;
  static String currency = 'ر.ي';
  static String appVersion = '1.0.0';
}
