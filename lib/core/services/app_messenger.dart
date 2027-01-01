import 'package:flutter/material.dart';
import '../widgets/app_toast.dart';

/// App-wide messenger so background work (cart writes, sync errors) can tell
/// the user something went wrong instead of failing silently.
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void showAppMessage(String text) {
  AppToast.showGlobal(text);
}
