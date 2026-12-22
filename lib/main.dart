import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'features/menu/data/repositories/firestore_menu_repository.dart';
import 'features/menu/presentation/providers/menu_provider.dart';
import 'features/orders/data/repositories/firestore_order_repository.dart';
import 'features/orders/presentation/providers/order_provider.dart';
import 'features/orders/presentation/screens/order_tracking_screen.dart';
import 'tool/seed_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  try {
    await seedFirestore();
  } catch (_) {
    // Firebase Security Rules may deny writes until they are configured.
  }

  runApp(
    ProviderScope(
      overrides: [
        menuRepositoryProvider.overrideWithValue(FirestoreMenuRepository()),
        orderRepositoryProvider.overrideWithValue(FirestoreOrderRepository()),
      ],
      child: const CafeteriaApp(),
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
