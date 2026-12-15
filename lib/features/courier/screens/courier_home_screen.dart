import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../screens/akun_screen.dart';
import '../models/courier_order.dart';
import '../navigation/courier_delivery_flow.dart';
import '../services/courier_order_service.dart';
import '../widgets/courier_order_card.dart';
import '../widgets/new_order_bottom_sheet.dart';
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

  /// Tidak dipakai lagi oleh tab Akun (AkunScreen keluar sendiri), tetapi
  /// dipertahankan supaya pemanggil di eats_auth.dart tetap kompatibel.
  final VoidCallback? onSignOut;
  final String? signOutError;

  @override
  State<CourierHomeScreen> createState() => _CourierHomeScreenState();
}

class _CourierHomeScreenState extends State<CourierHomeScreen> {
  final _service = CourierOrderService();
  final _activityKey = GlobalKey<CourierActivityScreenState>();

  bool isOnline = true;
  bool _isShowingOrder = false;
  int _selectedIndex = 0;

  bool _loading = true;
  String? _loadError;
  List<CourierOrder> _available = const [];
  List<CourierOrder> _mine = const [];
  Timer? _poller;

  /// Pesanan tawaran yang sudah ditolak di sesi ini (tidak ditawarkan lagi).
  final Set<String> _skipped = {};

  @override
  void initState() {
    super.initState();
    _refresh();
    // Pesanan baru masuk dari HP lain, jadi dicek ulang berkala saat online.
    _poller = Timer.periodic(const Duration(seconds: 15), (_) {
      if (isOnline && !_isShowingOrder && _selectedIndex == 0) {
        _refresh(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _refresh({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _service.getAvailableOrders(),
        _service.getMyOrders(),
      ]);
      if (!mounted) return;
      setState(() {
        _available =
            results[0].where((o) => !_skipped.contains(o.id)).toList();
        _mine = results[1];
        _loadError = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Gagal memuat pesanan. Tarik ke bawah untuk mencoba lagi.';
      });
    }
  }

  CourierOrder? get _ongoing =>
      _mine.where((o) => o.isOngoing).firstOrNull;

  bool _isToday(DateTime? time) {
    if (time == null) return false;
    final now = DateTime.now();
    return time.year == now.year &&
        time.month == now.month &&
        time.day == now.day;
  }

  List<CourierOrder> get _deliveredToday =>
      _mine
          .where((o) => o.status == 'delivered' && _isToday(o.createdAt))
          .toList();

  String _shortRupiah(int value) {
    if (value >= 1000) {
      return 'Rp ${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}k';
    }
    return 'Rp $value';
  }

  // Mengganti tab navigasi Courier
  void _onTabSelected(int index) {
    if (_selectedIndex == index) return;

    setState(() {
      _selectedIndex = index;
    });
    if (index == 0) _refresh(silent: true);
    if (index == 1) _activityKey.currentState?.reload();
  }

  Future<void> _continueDelivery(CourierOrder order) async {
    await CourierDeliveryFlow.start(context, order: order, service: _service);
    if (mounted) _refresh(silent: true);
  }

  // Menampilkan penawaran pesanan
  Future<void> _showOffer(CourierOrder order) async {
    if (!isOnline || _isShowingOrder) return;
    if (_ongoing != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selesaikan pengantaran yang sedang berjalan dulu.'),
        ),
      );
      return;
    }

    setState(() {
      _isShowingOrder = true;
    });

    try {
      final result = await NewOrderBottomSheet.show(context, order: order);

      if (!mounted) return;

      switch (result) {
        case CourierOfferDecision.accepted:
          final accept = await _service.acceptOrder(order.id);
          if (!mounted) return;
          if (!accept.isSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(accept.message)),
            );
            await _refresh(silent: true);
            break;
          }
          await _continueDelivery(order);
          break;

        case CourierOfferDecision.rejected:
          _skipped.add(order.id);
          setState(() {
            _available = _available.where((o) => o.id != order.id).toList();
          });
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
    // Tab Akun memakai AkunScreen bersama (sudah punya navbar sendiri),
    // jadi navbar kurir disembunyikan agar tidak dobel.
    final showAccount = _selectedIndex == 2;

    return Scaffold(
      backgroundColor: AppColors.background,

      // Menyimpan keadaan masing-masing halaman
      // ketika berpindah tab.
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHomeContent(),
          CourierActivityScreen(
            key: _activityKey,
            service: _service,
            onContinue: _continueDelivery,
          ),
          if (showAccount)
            AkunScreen(onNavTap: _onTabSelected)
          else
            const SizedBox.shrink(),
        ],
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: showAccount
          ? null
          : BottomNavigationBar(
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

    final ongoing = _ongoing;
    final deliveredToday = _deliveredToday;
    final earningsToday =
        deliveredToday.fold(0, (total, o) => total + o.deliveryFee);

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
                    if (value) _refresh(silent: true);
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
                _statCard('SELESAI', '${deliveredToday.length}'),
                const SizedBox(width: 8),
                _statCard('PENGHASILAN', _shortRupiah(earningsToday)),
                const SizedBox(width: 8),
                // Belum ada tabel rating kurir.
                _statCard('RATING', '-'),
              ],
            ),

            const SizedBox(height: 30),

            // PESANAN MASUK
            Text('Pesanan Masuk', style: textTheme.titleMedium),

            const SizedBox(height: 12),

            // PENGANTARAN YANG SEDANG BERJALAN
            if (ongoing != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengantaran berjalan · #${ongoing.code}',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${ongoing.tenantName} → ${ongoing.deliveryAddress}',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => _continueDelivery(ongoing),
                      child: Text(
                        ongoing.isPickedUp
                            ? 'Lanjut ke Pemesan'
                            : 'Ambil Pesanan di Warung',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
            ],

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (isOnline && _available.isNotEmpty)
              ...[
                for (final order in _available)
                  InkWell(
                    onTap: _isShowingOrder ? null : () => _showOffer(order),
                    child: CourierOrderCard(order: order),
                  ),
              ]
            else
              // EMPTY STATE PESANAN
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 55, horizontal: 20),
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
                      !isOnline
                          ? 'Kamu sedang offline'
                          : (_loadError ?? 'Menunggu pesanan masuk...'),
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isOnline
                          ? 'Pesanan muncul setelah diterima warung. '
                                'Tarik ke bawah untuk memuat ulang.'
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
