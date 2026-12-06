
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';

import 'features/buyer/cart/providers/cart_provider.dart';
import 'features/buyer/checkout/providers/checkout_provider.dart';
import 'features/seller/screens/seller_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://xteigclclzjfprfnylml.supabase.co',
    publishableKey: 'sb_publishable_a6j8H21KEZ3CV8vBhhZIKw_dpBNQeWL',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => CartProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => CheckoutProvider(),
        ),
      ],
      child: MaterialApp(
        title: 'eaTS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const MainScreen(),
      ),
    );
  }
}

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.restaurant_rounded,
                  size: 72,
                  color: Color(0xFF1B207A),
                ),
                const SizedBox(height: 20),
                const Text(
                  'eaTS',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B207A),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Jajan Cepat, Kuliah Tepat!',
                  style: TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 32),
                const Text(
                  'Selamat datang di eaTS',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Aplikasi pemesanan makanan untuk mahasiswa ITS.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // Sementara, sampai alur login per role selesai.
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SellerGate()),
                  ),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('Masuk sebagai Penjual'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
