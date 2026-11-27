import 'package:flutter/material.dart';

/// Menu details screen — implemented by Meresiet Zekiros.
class MenuDetailsScreen extends StatelessWidget {
  final String menuItemId;
  const MenuDetailsScreen({super.key, required this.menuItemId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text('Menu Details ($menuItemId) — Meresiet')),
    );
  }
}
