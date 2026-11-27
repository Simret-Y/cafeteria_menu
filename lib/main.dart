import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/orders/presentation/screens/order_tracking_screen.dart';

/// Entry point for the Cafeteria App — Milestone 1 prototype.
///
/// NOTE: This is a minimal main.dart that shows Tinsae's Order Tracking
/// screen directly.  Simret's core/ routing layer (go_router + ProviderScope
/// + AppBottomNav) will wrap this screen once navigation is integrated.
void main() {
  runApp(
    const ProviderScope(
      child: CafeteriaApp(),
    ),
  );
}

class CafeteriaApp extends StatelessWidget {
  const CafeteriaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cafeteria App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF97316),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      // Order Tracking screen is Tinsae's screen; routing will be
      // delegated to Simret's app_router.dart in the final integration.
      home: const OrderTrackingScreen(),
    );
  }
}
