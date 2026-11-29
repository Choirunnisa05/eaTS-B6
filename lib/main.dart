import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme/app_theme.dart';
import 'features/seller/data/seller_repository.dart';
import 'features/seller/providers/seller_provider.dart';
import 'features/seller/screens/seller_home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://xteigclclzjfprfnylml.supabase.co',
    publishableKey: 'sb_publishable_a6j8H21KEZ3CV8vBhhZIKw_dpBNQeWL',
  );

  runApp(
    // Provider dipasang di atas MaterialApp supaya bisa dibaca semua halaman,
    // termasuk halaman yang dibuka dengan Navigator.push (Edit Menu).
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          // Sementara memakai data contoh. Nanti ganti dengan repository
          // Supabase tanpa perlu mengubah screen.
          create: (_) => SellerProvider(DummySellerRepository())..load(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'eaTS',
      debugShowCheckedModeBanner: false,

      // Global Theme eaTS
      theme: AppTheme.lightTheme,

      // Sementara: langsung buka halaman Penjual.
      // Nanti diarahkan dari alur login sesuai role pengguna.
      home: const SellerHomeScreen(),
    );
  }
}
