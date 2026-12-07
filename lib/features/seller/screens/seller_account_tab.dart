import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';

/// Tab "Akun" penjual.
///
/// Halaman Akun (termasuk versi Penjual) dikerjakan di branch
/// feature/profile-settings: `AkunScreen` di lib/screens/akun_screen.dart.
/// Setelah branch itu di-merge ke main, ganti widget ini di
/// seller_home_screen.dart dengan:
///
///   AkunScreen(onNavTap: (index) => setState(() => _index = index))
///
/// Widget ini hanya pengganti sementara supaya tab Akun tidak kosong.
class SellerAccountTab extends StatelessWidget {
  const SellerAccountTab({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final email = _emailSaatIni();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Text('Akun', style: textTheme.titleLarge?.copyWith(color: Colors.white)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_outline, size: 56, color: AppColors.textSecondary),
              const SizedBox(height: 12),
              Text('Halaman Akun', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Akan memakai halaman Akun dari branch feature/profile-settings.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
              if (email != null) ...[
                const SizedBox(height: 24),
                Text('Masuk sebagai $email', style: textTheme.bodyMedium),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => Supabase.instance.client.auth.signOut(),
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Email akun yang sedang login (null saat memakai data contoh).
  String? _emailSaatIni() {
    try {
      return Supabase.instance.client.auth.currentUser?.email;
    } catch (_) {
      return null; // Supabase belum diinisialisasi (misalnya saat test).
    }
  }
}
