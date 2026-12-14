import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../screens/akun_screen.dart';
import '../models/seller_order.dart';
import '../providers/seller_provider.dart';
import '../widgets/seller_bottom_nav.dart';
import 'orders_screen.dart';
import 'outlet_screen.dart';

/// Halaman utama penjual dengan navigasi bawah: Pesanan, Outlet, Akun.
///
/// Berpindah tab hanya mengganti isi halaman (IndexedStack), bukan push
/// halaman baru, jadi posisi scroll dan isi tiap tab tetap tersimpan.
class SellerHomeScreen extends StatefulWidget {
  const SellerHomeScreen({super.key, this.autoRefresh = true});

  /// Cek pesanan baru berkala. Dimatikan di widget test.
  final bool autoRefresh;

  @override
  State<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends State<SellerHomeScreen> {
  // Tab terpilih adalah ephemeral state, cukup pakai setState.
  int _index = 0;
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    if (widget.autoRefresh) {
      // Pesanan dibuat pembeli dari HP lain, jadi dicek ulang tiap 20 detik.
      _poller = Timer.periodic(const Duration(seconds: 20), (_) {
        if (mounted && _index == 0) {
          context.read<SellerProvider>().refreshOrders();
        }
      });
    }
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() => _index = index);
    // Data warung mungkin diubah lewat Edit Profil di tab Akun.
    if (index != 2) context.read<SellerProvider>().refreshOrders();
  }

  @override
  Widget build(BuildContext context) {
    final masukCount = context.select<SellerProvider, int>(
      (p) => p.countFor(SellerOrderTab.masuk),
    );

    // Tab Akun memakai AkunScreen bersama (lib/screens/akun_screen.dart)
    // yang sudah punya navbar sendiri, jadi navbar penjual disembunyikan.
    final showAccount = _index == 2;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const OrdersScreen(),
          const OutletScreen(),
          if (showAccount)
            AkunScreen(onNavTap: _selectTab)
          else
            const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: showAccount
          ? null
          : SellerBottomNav(
              currentIndex: _index,
              badgeCount: masukCount,
              onTap: _selectTab,
            ),
    );
  }
}
