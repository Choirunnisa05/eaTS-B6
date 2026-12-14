import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/order_status.dart';
import '../services/order_service.dart';
import 'order_arrived_screen.dart';
import 'review_screen.dart';
import '../core/utils/formatters.dart';
import '../core/widgets/app_card.dart';

/// Warna teks gelap dan pil total di Figma. Belum ada di AppColors.
const _ink = AppColors.primary;

/// Status pesanan pembeli. Kalau [orderId] kosong, layar menampilkan
/// pesanan terbaru milik pembeli (dipakai tepat setelah checkout berhasil).
class OrderStatusScreen extends StatefulWidget {
  const OrderStatusScreen({super.key, this.orderId});

  final String? orderId;

  @override
  State<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends State<OrderStatusScreen> {
  final _service = OrderService();
  BuyerOrder? _order;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    _load();
    // Status diubah penjual/kurir dari HP lain, jadi dicek ulang berkala.
    _poller = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_order != null && isOrderActive(_order!.status)) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final id = widget.orderId ?? _order?.id;
      final order = id != null
          ? await _service.getOrderById(id)
          : await _service.getLatestOrder();
      if (!mounted) return;
      setState(() {
        _order = order;
        _loading = false;
        _error = order == null ? 'Pesanan tidak ditemukan.' : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent) _error = 'Gagal memuat pesanan. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  Future<void> _cancel() async {
    final order = _order;
    if (order == null || _busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: const Text('Pesanan yang dibatalkan tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final ok = await _service.cancelOrder(order.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? 'Pesanan dibatalkan.'
            : 'Pesanan sudah diterima penjual, tidak bisa dibatalkan.'),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal membatalkan: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
      await _load(silent: true);
    }
  }

  Future<void> _openArrived() async {
    final order = _order;
    if (order == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => OrderArrivedScreen(orderId: order.id)),
    );
    if (mounted) _load(silent: true);
  }

  Future<void> _openReview() async {
    final order = _order;
    if (order == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ReviewScreen(orderId: order.id)),
    );
  }

  void _contactCourier() {
    final phone = _order?.courierPhone;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(phone == null || phone.isEmpty
          ? 'Nomor kurir belum tersedia.'
          : 'Hubungi kurir di $phone'),
    ));
  }

  String _estimateText(BuyerOrder order) {
    switch (order.status) {
      case OrderStatusValue.delivered:
        return 'Sudah Tiba';
      case OrderStatusValue.cancelled:
        return 'Dibatalkan';
      case OrderStatusValue.pending:
        return 'Menunggu Warung';
    }
    final minutes = order.estimateMinutes;
    if (minutes != null && minutes > 0) {
      final eta = order.createdAt.add(Duration(minutes: minutes));
      final left = eta.difference(DateTime.now()).inMinutes;
      return left > 0 ? '~$left Menit lagi' : 'Sebentar lagi';
    }
    return orderStatusLabel(order.status);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _order == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final order = _order;
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error ?? 'Pesanan tidak ditemukan.',
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
              ],
            ),
          ),
        ),
      );
    }

    final cancelled = order.status == OrderStatusValue.cancelled;
    final hasCourier = order.courierId != null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          // Dibatasi lebarnya supaya di Chrome tampil seperti layar HP.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                // Bagian atas putih: judul + stepper.
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      bottom: BorderSide(color: AppColors.border),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    children: [
                      _Header(orderCode: order.code),
                      const SizedBox(height: 20),
                      _OrderStepper(currentStep: orderStepOf(order.status)),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => _load(silent: true),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                      child: Column(
                        children: [
                          _EstimateCard(text: _estimateText(order)),
                          const SizedBox(height: 14),
                          if (!cancelled) ...[
                            _CourierCard(
                              name: hasCourier
                                  ? (order.courierName ?? 'Kurir eaTS')
                                  : 'Mencari kurir...',
                              plate: order.courierPlate ?? '-',
                              rating: null,
                              onContact: hasCourier ? _contactCourier : null,
                            ),
                            const SizedBox(height: 14),
                          ],
                          _DropPointCard(
                            point: order.deliveryAddress ?? '-',
                            note: order.deliveryNotes?.isNotEmpty == true
                                ? order.deliveryNotes!
                                : 'Warung: ${order.tenantName}',
                          ),
                          const SizedBox(height: 14),
                          _OrderDetailCard(
                            items: [
                              for (final item in order.items)
                                {
                                  'name': item.name,
                                  'qty': item.quantity,
                                  'price': item.unitPrice,
                                },
                            ],
                            deliveryFee: order.deliveryFee,
                          ),
                          const SizedBox(height: 24),
                          if (order.status == OrderStatusValue.onDelivery)
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _openArrived,
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('Pesanan Sudah Sampai?'),
                              ),
                            ),
                          if (order.status == OrderStatusValue.delivered)
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _openReview,
                                icon: const Icon(Icons.star_rate_rounded),
                                label: const Text('Beri Ulasan'),
                              ),
                            ),
                          const SizedBox(height: 24),
                          if (!cancelled &&
                              order.status != OrderStatusValue.delivered)
                            _CancelSection(
                              canCancel: order.status ==
                                      OrderStatusValue.pending &&
                                  !_busy,
                              onCancel: _cancel,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12, top: 4),
          child: _TotalPill(total: order.totalAmount, itemCount: order.itemCount),
        ),
      ),
    );
  }
}

/// Judul pesanan + tombol share.
class _Header extends StatelessWidget {
  const _Header({required this.orderCode});
  final String orderCode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Pesanan #$orderCode',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: _ink, fontWeight: FontWeight.w800),
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.background,
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.copy, color: AppColors.primary, size: 20),
            tooltip: 'Salin kode pesanan',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: orderCode));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Kode $orderCode disalin')),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Stepper 4 tahap.
class _OrderStepper extends StatelessWidget {
  const _OrderStepper({required this.currentStep});
  final int currentStep;

  static const _labels = [
    'Pesanan Masuk',
    'Diproses Penjual',
    'Diantar Kurir',
    'Tiba di Titik',
  ];

  Widget _circle(int i) {
    final done = i < currentStep;
    final active = i == currentStep;
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (done || active) ? AppColors.primary : AppColors.background,
      ),
      child: Center(
        child: done
            ? const Icon(Icons.check, size: 16, color: AppColors.textWhite)
            : Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? AppColors.textWhite : AppColors.border,
                ),
              ),
      ),
    );
  }

  Color _labelColor(int i) {
    if (i < currentStep) return _ink;
    if (i == currentStep) return AppColors.primary;
    return AppColors.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(_labels.length, (i) {
        final isFirst = i == 0;
        final isLast = i == _labels.length - 1;
        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 3,
                      color: isFirst
                          ? Colors.transparent
                          : (i <= currentStep
                              ? AppColors.primary
                              : AppColors.border),
                    ),
                  ),
                  _circle(i),
                  Expanded(
                    child: Container(
                      height: 3,
                      color: isLast
                          ? Colors.transparent
                          : (i < currentStep
                              ? AppColors.primary
                              : AppColors.border),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _labels[i],
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      fontWeight:
                          i <= currentStep ? FontWeight.w700 : FontWeight.w500,
                      color: _labelColor(i),
                    ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

/// Kartu "Estimasi Tiba".
class _EstimateCard extends StatelessWidget {
  const _EstimateCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ESTIMASI TIBA',
                  style: textTheme.bodySmall?.copyWith(
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: textTheme.headlineLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.lightBlue,
            ),
            child: const Icon(Icons.hourglass_bottom,
                color: AppColors.primary, size: 24),
          ),
        ],
      ),
    );
  }
}

/// Kartu kurir: avatar, nama, plat, rating, tombol chat dan telepon.
class _CourierCard extends StatelessWidget {
  const _CourierCard({
    required this.name,
    required this.plate,
    required this.rating,
    this.onContact,
  });
  final String name;
  final String plate;

  /// Belum ada tabel rating kurir, jadi null = tampil "Baru".
  final double? rating;
  final VoidCallback? onContact;

  Widget _roundButton(IconData icon) {
    return Container(
      width: 46,
      height: 46,
      margin: const EdgeInsets.only(left: 8),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.background,
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 20, color: AppColors.primary),
        onPressed: onContact,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        children: [
          Stack(
            children: [
                            ClipOval(
                child: Image.asset(
                  'assets/images/karir.png',
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  // Kalau gambar gagal dimuat, tampilkan ikon orang.
                  errorBuilder: (context, error, stackTrace) =>
                      const CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.lightBlue,
                    child: Icon(Icons.person,
                        size: 34, color: AppColors.primary),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        plate,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.star, size: 15, color: AppColors.warning),
                    const SizedBox(width: 2),
                    Text(
                      rating?.toStringAsFixed(1) ?? 'Baru',
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _roundButton(Icons.chat_bubble),
          _roundButton(Icons.phone),
        ],
      ),
    );
  }
}

/// Kartu "Titik Antar" (latar merah muda).
class _DropPointCard extends StatelessWidget {
  const _DropPointCard({required this.point, required this.note});
  final String point;
  final String note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      color: AppColors.error.withValues(alpha: 0.06),
      borderColor: AppColors.error.withValues(alpha: 0.2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.error.withValues(alpha: 0.12),
            ),
            child:
                const Icon(Icons.my_location, color: AppColors.error, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TITIK ANTAR',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  point,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '"$note"',
                  style: textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu "Lihat Detail Pesanan" yang bisa dibuka dan ditutup.
class _OrderDetailCard extends StatefulWidget {
  const _OrderDetailCard({required this.items, required this.deliveryFee});
  final List<Map<String, dynamic>> items;
  final num deliveryFee;

  @override
  State<_OrderDetailCard> createState() => _OrderDetailCardState();
}

class _OrderDetailCardState extends State<_OrderDetailCard> {
  bool _open = true;

  Widget _row(BuildContext context, String left, String right) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            left,
            style: textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          Text(
            right,
            style: textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w800, color: _ink),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.receipt_long,
                      size: 20, color: AppColors.textSecondary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Lihat Detail Pesanan',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
                Icon(
                  _open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          if (_open) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            for (final item in widget.items)
              _row(
                context,
                '${item['qty']}x ${item['name']}',
                formatRupiah((item['price'] as num) * (item['qty'] as int)),
              ),
            _row(context, 'Biaya Pengantaran', formatRupiah(widget.deliveryFee)),
          ],
        ],
      ),
    );
  }
}

/// Tombol "Batalkan Pesanan" + keterangan.
class _CancelSection extends StatelessWidget {
  const _CancelSection({required this.canCancel, required this.onCancel});
  final bool canCancel;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final color =
        canCancel ? AppColors.error : AppColors.error.withValues(alpha: 0.4);
    return Column(
      children: [
        InkWell(
          onTap: canCancel ? onCancel : null,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cancel, size: 20, color: color),
                const SizedBox(width: 8),
                Text(
                  'Batalkan Pesanan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                ),
              ],
            ),
          ),
        ),
        if (!canCancel) ...[
          const SizedBox(height: 6),
          Text(
            'Pesanan tidak dapat dibatalkan karena penjual sedang menyiapkan pesananmu.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

/// Pil total di bagian bawah layar.
class _TotalPill extends StatelessWidget {
  const _TotalPill({required this.total, required this.itemCount});
  final num total;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1, // tinggi hanya sebesar pil
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
        decoration: BoxDecoration(
          color: _ink,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Total: ${formatRupiah(total)}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textWhite,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Container(
              width: 1,
              height: 16,
              margin: const EdgeInsets.symmetric(horizontal: 14),
              color: Colors.white38,
            ),
            Text(
              '$itemCount Items',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}