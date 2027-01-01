import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// App-wide messenger so background work (cart writes, sync errors) can tell
/// the user something went wrong instead of failing silently.
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void showAppMessage(String text) {
  final m = appMessengerKey.currentState;
  if (m == null) return;
  m.hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      backgroundColor: AppColors.primaryDark,
      content: Text(
        text,
        style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: Colors.white),
      ),
    ),
  );
}
