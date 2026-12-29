import 'branch_service.dart';

class AppConstants {
  static String get storeName => BranchService.selected.displayName;
  static String get branchShortName => BranchService.selected.name;
  static String get storeTagline => BranchService.selected.displayName;
  static const String appVersion = '1.0.0';
}
