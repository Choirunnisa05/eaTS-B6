import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/buyer_bottom_nav.dart';
import 'order_status_screen.dart';
import '../core/widgets/dashed_divider.dart';

enum _OrderState { diproses, selesai, dibatalkan }

enum _Filter { semua, aktif, selesai, dibatalkan }

class _OrderSummary {
  const _OrderSummary({
    required this.tenantName,
    required this.date,
    required this.itemsText,
    required this.total,
    required this.state,
  });

  final String tenantName;
  final String date;
  final String itemsText;
  final num total;
  final _OrderState state;
}

class OrderActivityScreen extends StatefulWidget {
  const OrderActivityScreen({super.key});

  @override
  State<OrderActivityScreen> createState() => _OrderActivityScreenState();
}

class _OrderActivityScreenState extends State<OrderActivityScreen> {
  // ===== Data dummy, nanti diganti OrderService.getMyOrders() =====
  static const List<_OrderSummary> _orders = [
    _OrderSummary(
      tenantName: 'Warung Ibu Siti',
      date: '12 Jun 2024 • 12:30',
      itemsText: '1× Nasi Goreng Spesial, 1× Es Teh',
      total: 25000,
      state: _OrderState.diproses,
    ),
    _OrderSummary(
      tenantName: 'Ayam Geprek ITS',
      date: '10 Jun 2024 • 18:15',
      itemsText: '1× Paket Geprek Blarr Level 5',
      total: 18000,
      state: _OrderState.selesai,
    ),
    _OrderSummary(
      tenantName: 'Kopi Kampus',
      date: '08 Jun 2024 • 09:00',
      itemsText: '2× Caramel Macchiato',
      total: 44000,
      state: _OrderState.dibatalkan,
    ),
    _OrderSummary(
      tenantName: 'Mie Ayam Pak Kumis',
      date: '06 Jun 2024 • 12:10',
      itemsText: '1× Mie Ayam Bakso, 1× Es Jeruk',
      total: 22000,
      state: _OrderState.selesai,
    ),
    _OrderSummary(
      tenantName: 'Warung Bu Kris',
      date: '04 Jun 2024 • 13:05',
      itemsText: '1× Nasi Ayam Geprek, 2× Es Teh',
      total: 25000,
      state: _OrderState.selesai,
    ),
    _OrderSummary(
      tenantName: 'Kantin Teknik',
      date: '02 Jun 2024 • 11:40',
      itemsText: '1× Soto Ayam',
      total: 15000,
      state: _OrderState.dibatalkan,
    ),
  ];

  _Filter _filter = _Filter.semua;

  static const _filterLabels = {
    _Filter.semua: 'Semua',
    _Filter.aktif: 'Aktif',
    _Filter.selesai: 'Selesai',
    _Filter.dibatalkan: 'Dibatalkan',
  };

  List<_OrderSummary> get _current {
    if (_filter == _Filter.semua || _filter == _Filter.aktif) {
      return _orders.where((o) => o.state == _OrderState.diproses).toList();
    }
    return [];
  }

  List<_OrderSummary> get _history {
    return _orders.where((o) {
      if (o.state == _OrderState.diproses) return false;
      switch (_filter) {
        case _Filter.semua:
          return true;
        case _Filter.aktif:
          return false;
        case _Filter.selesai:
          return o.state == _OrderState.selesai;
        case _Filter.dibatalkan:
          return o.state == _OrderState.dibatalkan;
      }
    }).toList();
  }

  void _openStatus() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const OrderStatusScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    final history = _history;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                // Bagian atas putih: judul + chip filter.
                Container(
                  width: double.infinity,
                  color: AppColors.surface,
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ActivityHeader(),
                      _FilterChips(
                        labels: _filterLabels,
                        selected: _filter,
                        onSelected: (f) => setState(() => _filter = f),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: (current.isEmpty && history.isEmpty)
                      ? Center(
                          child: Text(
                            'Belum ada pesanan.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                          children: [
                            if (current.isNotEmpty) ...[
                              const _SectionLabel('PESANAN SAAT INI'),
                              for (final o in current)
                                _OrderCard(order: o, onDetail: _openStatus),
                            ],
                            if (history.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const _SectionLabel('RIWAYAT PESANAN'),
                              for (final o in history)
                                _OrderCard(
                                  order: o,
                                  onDetail: () {
                                    // TODO: buka detail riwayat / halaman ulasan
                                  },
                                ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const BuyerBottomNav(currentIndex: 1),
    );
  }
}

/// Judul + ikon cari dan titik tiga.
class _ActivityHeader extends StatelessWidget {
  const _ActivityHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 8, 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Aktivitas Pesanan',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search, color: AppColors.textSecondary),
            onPressed: () {}, // TODO: pencarian pesanan
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

/// Chip filter yang bisa digeser ke samping.
class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final Map<_Filter, String> labels;
  final _Filter selected;
  final ValueChanged<_Filter> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (final entry in labels.entries)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                onTap: () => onSelected(entry.key),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  decoration: BoxDecoration(
                    color: entry.key == selected
                        ? AppColors.primary
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    entry.value,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: entry.key == selected
                              ? AppColors.textWhite
                              : AppColors.textSecondary,
                        ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 14),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
      ),
    );
  }
}



/// Badge status (DIPROSES / SELESAI / DIBATALKAN).
class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.state);
  final _OrderState state;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final Color color;
    switch (state) {
      case _OrderState.diproses:
        label = 'DIPROSES';
        color = AppColors.warning;
      case _OrderState.selesai:
        label = 'SELESAI';
        color = AppColors.success;
      case _OrderState.dibatalkan:
        label = 'DIBATALKAN';
        color = AppColors.error;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

/// Satu kartu pesanan. Isi dan tombol menyesuaikan status.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onDetail});

  final _OrderSummary order;
  final VoidCallback onDetail;

  static const double _buttonHeight = 52;

  Widget _buttons() {
    switch (order.state) {
      case _OrderState.diproses:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onDetail,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  shape: const StadiumBorder(),
                  minimumSize: const Size.fromHeight(_buttonHeight),
                ),
                child: const Text(
                  'Lihat Detail',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: _buttonHeight,
              height: _buttonHeight,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: IconButton(
                icon: const Icon(Icons.chat_bubble,
                    color: AppColors.textWhite, size: 22),
                onPressed: () {}, // TODO: chat dengan penjual / kurir
              ),
            ),
          ],
        );
      case _OrderState.selesai:
        return Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: onDetail,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  backgroundColor: AppColors.lightBlue,
                  shape: const StadiumBorder(),
                  minimumSize: const Size.fromHeight(_buttonHeight),
                ),
                child: const Text(
                  'Lihat Detail',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextButton(
                onPressed: () {}, // TODO: isi ulang keranjang dari pesanan ini
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textWhite,
                  backgroundColor: AppColors.primary,
                  shape: const StadiumBorder(),
                  minimumSize: const Size.fromHeight(_buttonHeight),
                ),
                child: const Text(
                  'Pesan Lagi',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
          ],
        );
      case _OrderState.dibatalkan:
        return TextButton(
          onPressed: null, // nonaktif
          style: TextButton.styleFrom(
            disabledForegroundColor: AppColors.textSecondary,
            disabledBackgroundColor: AppColors.lightBlue,
            shape: const StadiumBorder(),
            minimumSize: const Size.fromHeight(_buttonHeight),
          ),
          child: const Text(
            'Lihat Detail',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isActive = order.state == _OrderState.diproses;
    final isCancelled = order.state == _OrderState.dibatalkan;

    final priceText = Text(
      formatRupiah(order.total),
      style: textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w800,
        decoration: isCancelled ? TextDecoration.lineThrough : null,
      ),
    );

    final itemsText = Text(
      order.itemsText,
      style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      // Pesanan dibatalkan ditampilkan lebih pudar.
      child: Opacity(
        opacity: isCancelled ? 0.6 : 1,
        child: AppCard(
          radius: 26,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.storefront_rounded,
                        color: AppColors.primary, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.tenantName,
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(order.date, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                  _StatusBadge(order.state),
                ],
              ),
              const SizedBox(height: 16),
              if (isActive) ...[
                const DashedDivider(),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: itemsText),
                    const SizedBox(width: 12),
                    priceText,
                  ],
                ),
                const SizedBox(height: 16),
                const DashedDivider(),
              ] else ...[
                const SizedBox(height: 8),
                itemsText,
                const SizedBox(height: 4),
                priceText,
              ],
              const SizedBox(height: 20),
              _buttons(),
            ],
          ),
        ),
      ),
    );
  }
}