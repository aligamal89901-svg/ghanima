import 'package:flutter/material.dart';

final GlobalKey<ScaffoldState> shellScaffoldKey = GlobalKey<ScaffoldState>();

class AppDrawerButton extends StatelessWidget {
  const AppDrawerButton({super.key});
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'القائمة',
      icon: const Icon(Icons.menu_rounded),
      onPressed: () => shellScaffoldKey.currentState?.openEndDrawer(),
    );
  }
}
