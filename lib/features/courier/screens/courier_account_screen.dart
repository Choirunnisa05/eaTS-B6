import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class CourierAccountScreen extends StatelessWidget {
  final String courierName;
  final String courierCode;
  final bool isOnline;
  final VoidCallback? onSignOut;

  const CourierAccountScreen({
    super.key,
    this.courierName = 'Rizky Hidayat',
    this.courierCode = 'L 4521 XY',
    this.isOnline = true,
    this.onSignOut,
  });

  void _showFeatureMessage(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature belum tersedia pada versi simulasi.')),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    if (onSignOut == null) {
      _showFeatureMessage(context, 'Logout');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Apakah kamu yakin ingin keluar dari akun Courier?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      onSignOut?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final initials = courierName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER PROFIL KURIR
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 36),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  // AVATAR
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white54, width: 2),
                    ),
                    child: CircleAvatar(
                      backgroundColor: AppColors.lightBlue,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // NAMA KURIR
                  Text(
                    courierName,
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  // NOMOR KENDARAAN
                  Text(
                    courierCode,
                    style: textTheme.bodySmall?.copyWith(color: Colors.white70),
                  ),

                  const SizedBox(height: 12),

                  // ROLE KURIR
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Kurir',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // KONTEN AKUN
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // STATISTIK PROFIL
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          _profileStat(context, '89', 'Total Antar'),

                          Container(
                            height: 42,
                            width: 1,
                            color: AppColors.border,
                          ),

                          _profileStat(context, '4.9 ⭐', 'Rating'),

                          Container(
                            height: 42,
                            width: 1,
                            color: AppColors.border,
                          ),

                          _profileStat(context, '1,2Jt', 'Bulan Ini'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 26),

                    // JUDUL PENGATURAN
                    Text(
                      'PENGATURAN',
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // MENU PENGATURAN
                    _menuCard(
                      context,
                      items: const [
                        _AccountMenuItem(
                          icon: Icons.person_outline,
                          label: 'Edit Profil',
                        ),
                        _AccountMenuItem(
                          icon: Icons.account_balance_outlined,
                          label: 'Rekening Penarikan',
                        ),
                        _AccountMenuItem(
                          icon: Icons.show_chart,
                          label: 'Riwayat Penghasilan',
                        ),
                        _AccountMenuItem(
                          icon: Icons.notifications_outlined,
                          label: 'Pengaturan Notifikasi',
                          notificationCount: 3,
                        ),
                        _AccountMenuItem(
                          icon: Icons.help_outline,
                          label: 'Bantuan',
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // TOMBOL KELUAR
                    // Material digunakan agar ListTile
                    // memiliki permukaan ink yang benar.
                    Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: const Icon(
                          Icons.logout,
                          color: Colors.redAccent,
                        ),
                        title: const Text(
                          'Keluar',
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: Colors.redAccent,
                        ),
                        onTap: () => _confirmSignOut(context),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // STATUS ONLINE / OFFLINE
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isOnline
                              ? AppColors.success.withValues(alpha: 0.12)
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 9,
                              color: isOnline
                                  ? AppColors.success
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              isOnline ? 'Online sekarang' : 'Sedang offline',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // VERSI APLIKASI
                    Center(
                      child: Text(
                        'eaTS v2.0 · Kurir',
                        style: textTheme.bodySmall,
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // REUSABLE STATISTICS WIDGET
  Widget _profileStat(BuildContext context, String value, String label) {
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }

  // MENU PENGATURAN DENGAN MATERIAL
  Widget _menuCard(
    BuildContext context, {
    required List<_AccountMenuItem> items,
  }) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            ListTile(
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary,
                child: Icon(items[i].icon, size: 18, color: Colors.white),
              ),

              title: Text(
                items[i].label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),

              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (items[i].notificationCount != null)
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${items[i].notificationCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                      ),
                    ),

                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),

              onTap: () => _showFeatureMessage(context, items[i].label),
            ),

            if (i < items.length - 1) const Divider(height: 1, indent: 62),
          ],
        ],
      ),
    );
  }
}

// MODEL MENU PENGATURAN
class _AccountMenuItem {
  final IconData icon;
  final String label;
  final int? notificationCount;

  const _AccountMenuItem({
    required this.icon,
    required this.label,
    this.notificationCount,
  });
}
