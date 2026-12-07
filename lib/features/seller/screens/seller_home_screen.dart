import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/seller_order.dart';
import '../providers/seller_provider.dart';
import '../widgets/seller_bottom_nav.dart';
import 'orders_screen.dart';
import 'outlet_screen.dart';
import 'seller_account_tab.dart';

/// Halaman utama penjual dengan navigasi bawah: Pesanan, Outlet, Akun.
///
/// Berpindah tab hanya mengganti isi halaman (IndexedStack), bukan push
/// halaman baru, jadi posisi scroll dan isi tiap tab tetap tersimpan.
class SellerHomeScreen extends StatefulWidget {
  const SellerHomeScreen({super.key});

  @override
  State<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends State<SellerHomeScreen> {
  // Tab terpilih adalah ephemeral state, cukup pakai setState.
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final masukCount = context.select<SellerProvider, int>(
      (p) => p.countFor(SellerOrderTab.masuk),
    );

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          OrdersScreen(),
          OutletScreen(),
          SellerAccountTab(),
        ],
      ),
      bottomNavigationBar: SellerBottomNav(
        currentIndex: _index,
        badgeCount: masukCount,
        onTap: (index) => setState(() => _index = index),
      ),
    );
  }
}
