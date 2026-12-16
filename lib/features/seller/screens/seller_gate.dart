import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/seller_repository.dart';
import '../data/supabase_seller_repository.dart';
import '../providers/seller_provider.dart';
import 'seller_home_screen.dart';

/// Pintu masuk modul penjual.
///
/// Dipanggil oleh EatsAuthGate (lib/eats_auth.dart) setelah login dengan
/// peran penjual. Membuat [SellerProvider] untuk akun itu, lalu menampilkan
/// [SellerHomeScreen]. Login dan logout diurus EatsAuthGate, jadi tidak ada
/// layar login khusus penjual lagi.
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
        // Sesi baru saja berakhir: EatsAuthGate akan kembali ke halaman login.
        if (user == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        return ChangeNotifierProvider(
          // Key berdasarkan id akun: kalau ganti akun, provider dibuat ulang
          // sehingga data penjual sebelumnya tidak terbawa.
          key: ValueKey(user.id),
          // Stok dikurangi dan dikembalikan oleh trigger database
          // (supabase_stok_otomatis.sql), jadi aplikasi tidak ikut
          // mengembalikan stok saat menolak pesanan (supaya tidak dobel).
          create: (_) => SellerProvider(
            SupabaseSellerRepository(),
            restoreStockOnReject: false,
          )..load(),
          child: const SellerHomeScreen(),
        );
      },
    );
  }
}
