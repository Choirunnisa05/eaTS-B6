import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/buyer_bottom_nav.dart';
import '../core/utils/order_status.dart';
import '../core/widgets/dashed_divider.dart';
import '../features/buyer/cart/models/cart_item.dart';
import '../features/buyer/cart/providers/cart_provider.dart';
import '../features/buyer/cart/screens/cart_screen.dart';
import '../services/order_service.dart';
import 'order_status_screen.dart';

enum _OrderState { diproses, selesai, dibatalkan }

enum _Filter { semua, aktif, selesai, dibatalkan }

_OrderState _stateOf(String status) {
  if (status == OrderStatusValue.delivered) return _OrderState.selesai;
  if (status == OrderStatusValue.cancelled) return _OrderState.dibatalkan;
  return _OrderState.diproses;
}

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String _formatDate(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)} ${_bulan[d.month - 1]} ${d.year} • '
      '${two(d.hour)}:${two(d.minute)}';
}

class _OrderSummary {
  _OrderSummary(this.order) : state = _stateOf(order.status);

  final BuyerOrder order;
  final _OrderState state;

  String get tenantName => order.tenantName;
  String get date => _formatDate(order.createdAt);
  String get itemsText =>
      order.itemsText.isEmpty ? 'Rincian menu tidak tersedia' : order.itemsText;
  num get total => order.totalAmount;
}

/// Tab Aktivitas pembeli: pesanan berjalan + riwayat dari tabel orders.
class OrderActivityScreen extends StatefulWidget {
  const OrderActivityScreen({super.key, this.onNavTap});

  /// Pindah tab navigasi bawah pembeli (0 Jelajahi, 1 Aktivitas, 2 Promo, 3 Akun).
  final ValueChanged<int>? onNavTap;

  @override
  State<OrderActivityScreen> createState() => _OrderActivityScreenState();
}

class _OrderActivityScreenState extends State<OrderActivityScreen> {
  final _service = OrderService();
  List<_OrderSummary> _orders = const [];
  bool _loading = true;
  String? _error;

  _Filter _filter = _Filter.semua;

  static const _filterLabels = {
    _Filter.semua: 'Semua',
    _Filter.aktif: 'Aktif',
    _Filter.selesai: 'Selesai',
    _Filter.dibatalkan: 'Dibatalkan',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _orders.isEmpty;
      _error = null;
    });
    try {
      final orders = await _service.getMyOrders();
      if (!mounted) return;
      setState(() {
        _orders = orders.map(_OrderSummary.new).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat pesanan. Tarik ke bawah untuk mencoba lagi.';
      });
    }
  }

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

  Future<void> _openStatus(_OrderSummary summary) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderStatusScreen(orderId: summary.order.id),
      ),
    );
    if (mounted) _load();
  }

  /// "Pesan Lagi": isi ulang keranjang dengan menu dari pesanan ini.
  void _orderAgain(_OrderSummary summary) {
    final cart = context.read<CartProvider>();
    final items = summary.order.items.where((i) => i.menuId != null).toList();
    if (items.isEmpty) return;
    cart.clearCart();
    for (final item in items) {
      cart.addItem(CartItem(
        menuId: item.menuId!,
        tenantId: summary.order.tenantId,
        name: item.name,
        price: item.unitPrice.round(),
        quantity: item.quantity,
      ));
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    final history = _history;

    Widget content;
    if (_loading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (current.isEmpty && history.isEmpty) {
      content = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 120),
            Center(
              child: Text(
                _error ?? 'Belum ada pesanan.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (_error == null) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => widget.onNavTap?.call(0),
                  child: const Text('Cari makanan di Jelajahi'),
                ),
              ),
            ],
          ],
        ),
      );
    } else {
      content = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          children: [
            if (current.isNotEmpty) ...[
              const _SectionLabel('PESANAN SAAT INI'),
              for (final o in current)
                _OrderCard(order: o, onDetail: () => _openStatus(o)),
            ],
            if (history.isNotEmpty) ...[
              const SizedBox(height: 8),
              const _SectionLabel('RIWAYAT PESANAN'),
              for (final o in history)
                _OrderCard(
                  order: o,
                  onDetail: () => _openStatus(o),
                  onOrderAgain: () => _orderAgain(o),
                ),
            ],
          ],
        ),
      );
    }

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
                      _ActivityHeader(onRefresh: _load),
                      _FilterChips(
                        labels: _filterLabels,
                        selected: _filter,
                        onSelected: (f) => setState(() => _filter = f),
                      ),
                    ],
                  ),
                ),
                Expanded(child: content),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar:
          BuyerBottomNav(currentIndex: 1, onTap: widget.onNavTap),
    );
  }
}

/// Judul + ikon cari dan titik tiga.
class _ActivityHeader extends StatelessWidget {
  const _ActivityHeader({required this.onRefresh});
  final Future<void> Function() onRefresh;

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
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
            onPressed: onRefresh,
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
  const _StatusBadge(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    // Label & warna dari helper bersama supaya sama dengan layar status.
    final label = orderStatusLabel(status).toUpperCase();
    final color = orderStatusColor(status);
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
  const _OrderCard({
    required this.order,
    required this.onDetail,
    this.onOrderAgain,
  });

  final _OrderSummary order;
  final VoidCallback onDetail;
  final VoidCallback? onOrderAgain;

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
                onPressed: onOrderAgain,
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
          onPressed: onDetail,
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
                  _StatusBadge(order.order.status),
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