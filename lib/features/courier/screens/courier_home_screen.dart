import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../navigation/courier_delivery_flow.dart';
import '../widgets/new_order_bottom_sheet.dart';
import 'courier_account_screen.dart';
import 'courier_activity_screen.dart';
import 'rejection_feedback_screen.dart';

class CourierHomeScreen extends StatefulWidget {
  const CourierHomeScreen({
    super.key,
    this.courierName = 'Kurir',
    this.onSignOut,
    this.signOutError,
  });

  final String courierName;
  final VoidCallback? onSignOut;
  final String? signOutError;

  @override
  State<CourierHomeScreen> createState() => _CourierHomeScreenState();
}

class _CourierHomeScreenState extends State<CourierHomeScreen> {
  bool isOnline = true;
  bool _isShowingOrder = false;
  int _selectedIndex = 0;

  // Mengganti tab navigasi Courier
  void _onTabSelected(int index) {
    if (_selectedIndex == index) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  // Menampilkan penawaran pesanan baru
  Future<void> _showNewOrder() async {
    if (!isOnline || _isShowingOrder) return;

    setState(() {
      _isShowingOrder = true;
    });

    try {
      final result = await NewOrderBottomSheet.show(context);

      if (!mounted) return;

      switch (result) {
        case CourierOfferDecision.accepted:
          // Simulasi pengantaran lengkap.
          // Belum mengubah database Supabase.
          await CourierDeliveryFlow.start(
            context,
            order: NewOrderBottomSheet.sampleOrder,
            buyerName: 'Pembeli',
          );
          break;

        case CourierOfferDecision.rejected:
          await Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => const RejectionFeedbackScreen(),
            ),
          );
          break;

        case CourierOfferDecision.expired:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Waktu penawaran telah habis.')),
          );
          break;

        case null:
          return;
      }
    } finally {
      if (mounted) {
        setState(() {
          _isShowingOrder = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      // Menyimpan keadaan masing-masing halaman
      // ketika berpindah tab.
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHomeContent(),
          const CourierActivityScreen(),
          CourierAccountScreen(
            courierName: widget.courierName,
            isOnline: isOnline,
            onSignOut: widget.onSignOut,
          ),
        ],
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onTabSelected,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Tugas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_outlined),
            activeIcon: Icon(Icons.history),
            label: 'Aktivitas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Akun',
          ),
        ],
      ),
    );
  }

  // HALAMAN BERANDA / TUGAS
  Widget _buildHomeContent() {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER KURIR
            Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.lightBlue,
                  child: Icon(Icons.delivery_dining, color: AppColors.primary),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${widget.courierName}! 👋',
                        style: textTheme.titleLarge,
                      ),

                      Text(
                        isOnline ? 'Kamu sedang online' : 'Kamu sedang offline',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),

                // ONLINE / OFFLINE TOGGLE
                Switch(
                  value: isOnline,
                  onChanged: (value) {
                    setState(() {
                      isOnline = value;
                    });
                  },
                ),
              ],
            ),

            if (widget.signOutError case final error?) ...[
              const SizedBox(height: 12),
              Text(
                error,
                style: textTheme.bodySmall?.copyWith(color: AppColors.error),
              ),
            ],

            const SizedBox(height: 20),

            // STATUS KETERSEDIAAN KURIR
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: isOnline ? AppColors.success : AppColors.textSecondary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isOnline ? '✓ Siap menerima pesanan baru' : 'Sedang offline',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textWhite,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 25),

            // STATISTIK HARI INI
            Text('Statistik Hari Ini', style: textTheme.titleMedium),

            const SizedBox(height: 12),

            Row(
              children: [
                _statCard('SELESAI', '12'),
                const SizedBox(width: 8),
                _statCard('PENGHASILAN', 'Rp 45k'),
                const SizedBox(width: 8),
                _statCard('RATING', '4.8 ⭐'),
              ],
            ),

            const SizedBox(height: 30),

            // PESANAN MASUK
            Text('Pesanan Masuk', style: textTheme.titleMedium),

            const SizedBox(height: 12),

            // TOMBOL SIMULASI
            if (isOnline)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isShowingOrder ? null : _showNewOrder,
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('Simulasikan Pesanan Baru'),
                ),
              ),

            const SizedBox(height: 15),

            // EMPTY STATE PESANAN
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 55, horizontal: 20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.access_time_filled,
                    size: 48,
                    color: AppColors.textSecondary,
                  ),

                  const SizedBox(height: 15),

                  Text(
                    isOnline
                        ? 'Menunggu pesanan masuk...'
                        : 'Kamu sedang offline',
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    isOnline
                        ? 'Tetaplah berada di dekat area kampus '
                              'untuk mendapatkan pesanan lebih cepat.'
                        : 'Aktifkan status online untuk '
                              'menerima pesanan.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // REUSABLE STATISTICS CARD
  Widget _statCard(String title, String value) {
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 5),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(title, style: textTheme.bodySmall?.copyWith(fontSize: 10)),

            const SizedBox(height: 6),

            Text(value, style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
