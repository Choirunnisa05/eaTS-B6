import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/seller_repository.dart';
import '../data/supabase_seller_repository.dart';
import '../providers/seller_provider.dart';
import 'seller_home_screen.dart';
import 'seller_login_screen.dart';

/// Pintu masuk modul penjual.
///
/// - Belum login: tampilkan [SellerLoginScreen].
/// - Sudah login: buat [SellerProvider] untuk akun itu, lalu tampilkan
///   [SellerHomeScreen].
///
/// Setelah fitur login kelompok (branch feat/auth) di-merge, alur login bisa
/// diarahkan langsung ke [SellerGate] atau [SellerHomeScreen] sesuai role.
class SellerGate extends StatelessWidget {
  const SellerGate({super.key, this.useDummyData = false});

  /// True: pakai data contoh tanpa login (untuk demo atau saat offline).
  final bool useDummyData;

  @override
  Widget build(BuildContext context) {
    if (useDummyData) {
      return ChangeNotifierProvider(
        create: (_) => SellerProvider(DummySellerRepository())..load(),
        child: const SellerHomeScreen(),
      );
    }

    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snapshot) {
        final user = auth.currentUser;
        if (user == null) return const SellerLoginScreen();

        return ChangeNotifierProvider(
          // Key berdasarkan id akun: kalau ganti akun, provider dibuat ulang
          // sehingga data penjual sebelumnya tidak terbawa.
          key: ValueKey(user.id),
          create: (_) => SellerProvider(SupabaseSellerRepository())..load(),
          child: const SellerHomeScreen(),
        );
      },
    );
  }
}
