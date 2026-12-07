import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../models/seller_order.dart';
import '../providers/seller_provider.dart';
import '../widgets/order_card.dart';
import '../widgets/seller_switch.dart';

/// Tab "Pesanan" / Dashboard Penjual (laporan Bab 2.2.7):
/// status buka-tutup warung dan daftar pesanan per status.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DefaultTabController(
      length: SellerOrderTab.values.length,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          centerTitle: true,
          toolbarHeight: 72,
          title: Text('Pesanan', style: textTheme.titleLarge?.copyWith(color: Colors.white)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: IconButton(
                tooltip: 'Notifikasi',
                onPressed: () {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(const SnackBar(content: Text('Notifikasi belum tersedia')));
                },
                style: IconButton.styleFrom(backgroundColor: const Color(0x1AFFFFFF)),
                icon: const Icon(Icons.notifications, color: Colors.white),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            const _StoreStatusBar(),
            const _OrderTabBar(),
            Expanded(
              child: TabBarView(
                children: [
                  for (final tab in SellerOrderTab.values) _OrderList(tab: tab),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu "Status Warung" dengan toggle Buka/Tutup (Bab 2.2.7.1).
class _StoreStatusBar extends StatelessWidget {
  const _StoreStatusBar();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SellerProvider>();
    final tenant = provider.tenant;
    final isOpen = tenant?.isOpen ?? false;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status Warung',
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  isOpen ? 'Pelanggan dapat memesan' : 'Warung tutup, tidak menerima pesanan baru',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            isOpen ? 'Buka' : 'Tutup',
            style: textTheme.labelLarge?.copyWith(
              color: isOpen ? AppColors.success : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          SellerSwitch(
            value: isOpen,
            onChanged: tenant == null
                ? null
                : (value) async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await provider.setOpen(value);
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(content: Text('Gagal mengubah status warung: $e')),
                      );
                    }
                  },
          ),
        ],
      ),
    );
  }
}

/// Tab Masuk / Diproses / Siap / Selesai / Batal (materi Week 4: Tab).
class _OrderTabBar extends StatelessWidget {
  const _OrderTabBar();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SellerProvider>();
    final textTheme = Theme.of(context).textTheme;
    final masukCount = provider.countFor(SellerOrderTab.masuk);

    return Material(
      color: AppColors.surface,
      child: TabBar(
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelColor: AppColors.textPrimary,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        indicatorColor: AppColors.primary,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: const Color(0x141A237E),
        tabs: [
          for (final tab in SellerOrderTab.values)
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(tab.label),
                  if (tab == SellerOrderTab.masuk && masukCount > 0) ...[
                    const SizedBox(width: 4),
                    Badge.count(
                      count: masukCount,
                      backgroundColor: const Color(0xFFE53935),
                      largeSize: 20,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Daftar pesanan dalam satu tab.
/// Dua pesanan pertama tampil lengkap, sisanya ringkas dan bisa dibuka
/// (laporan Bab 2.2.7.2).
class _OrderList extends StatefulWidget {
  const _OrderList({required this.tab});

  final SellerOrderTab tab;

  @override
  State<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends State<_OrderList> with AutomaticKeepAliveClientMixin {
  static const _jumlahKartuLengkap = 2;

  final Set<String> _expandedIds = {};
  final Set<String> _busyIds = {};

  @override
  bool get wantKeepAlive => true;

  Future<void> _changeStatus(
    SellerOrder order,
    Future<void> Function() action,
    String successMessage,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busyIds.add(order.id));
    try {
      await action();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Gagal memperbarui pesanan: $e')));
    } finally {
      if (mounted) setState(() => _busyIds.remove(order.id));
    }
  }

  Future<void> _confirmReject(SellerOrder order) async {
    final provider = context.read<SellerProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tolak pesanan?'),
        content: Text(
          'Pesanan ${order.displayCode} dari ${order.buyerName} akan dipindah ke tab Batal '
          'dan stok menunya dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _changeStatus(
        order,
        () => provider.rejectOrder(order),
        'Pesanan ${order.displayCode} ditolak',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final provider = context.watch<SellerProvider>();
    final orders = provider.ordersFor(widget.tab);

    if (provider.isLoading && orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: provider.load,
      child: orders.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 120),
                Icon(Icons.inbox_outlined, size: 48, color: AppColors.textSecondary.withAlpha(150)),
                const SizedBox(height: 12),
                Text(
                  'Belum ada pesanan di tab ${widget.tab.label}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              itemCount: orders.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final order = orders[index];
                final showFull = index < _jumlahKartuLengkap || _expandedIds.contains(order.id);
                if (!showFull) {
                  return OrderSummaryTile(
                    order: order,
                    onTap: () => setState(() => _expandedIds.add(order.id)),
                  );
                }
                return OrderCard(
                  order: order,
                  isBusy: _busyIds.contains(order.id),
                  onAccept: () => _changeStatus(
                    order,
                    () => provider.acceptOrder(order),
                    'Pesanan ${order.displayCode} diterima',
                  ),
                  onReject: () => _confirmReject(order),
                  onMarkReady: () => _changeStatus(
                    order,
                    () => provider.markOrderReady(order),
                    'Pesanan ${order.displayCode} siap',
                  ),
                );
              },
            ),
    );
  }
}
