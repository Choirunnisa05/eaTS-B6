import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../core/widgets/app_card.dart';

/// Warna teks gelap dan pil total di Figma. Belum ada di AppColors.
const _ink = Color(0xFF0F1235);

class OrderStatusScreen extends StatelessWidget {
  const OrderStatusScreen({super.key});

  // ===== Data dummy, nanti diganti data dari Supabase (OrderService) =====
  static const String _orderCode = 'eaTS-0042';
  static const int _currentStep = 1; // 0 = Pesanan Masuk ... 3 = Tiba di Titik
  static const String _estimasi = '~12 Menit lagi';
  static const String _courierName = 'Rizky';
  static const String _courierPlate = 'L 1234 AB';
  static const double _courierRating = 4.9;
  static const String _dropPoint = 'Lobby Gedung Informatika';
  static const String _dropNote = 'Harap standby di lokasi agar mudah ditemui';
  static const num _deliveryFee = 5000;
  static const List<Map<String, dynamic>> _items = [
    {'name': 'Nasi Ayam Geprek', 'qty': 1, 'price': 15000},
    {'name': 'Es Teh', 'qty': 2, 'price': 2500},
  ];

  num get _subtotal => _items.fold<num>(
      0, (sum, i) => sum + (i['price'] as num) * (i['qty'] as int));
  num get _total => _subtotal + _deliveryFee;
  int get _itemCount =>
      _items.fold<int>(0, (sum, i) => sum + (i['qty'] as int));

  @override
  Widget build(BuildContext context) {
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
                  child: const Column(
                    children: [
                      _Header(orderCode: _orderCode),
                      SizedBox(height: 20),
                      _OrderStepper(currentStep: _currentStep),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                    child: Column(
                      children: [
                        const _EstimateCard(text: _estimasi),
                        const SizedBox(height: 14),
                        const _CourierCard(
                          name: _courierName,
                          plate: _courierPlate,
                          rating: _courierRating,
                        ),
                        const SizedBox(height: 14),
                        const _DropPointCard(
                          point: _dropPoint,
                          note: _dropNote,
                        ),
                        const SizedBox(height: 14),
                        _OrderDetailCard(
                          items: _items,
                          deliveryFee: _deliveryFee,
                        ),
                        const SizedBox(height: 32),
                        _CancelSection(canCancel: _currentStep == 0),
                      ],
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
          child: _TotalPill(total: _total, itemCount: _itemCount),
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
            icon: const Icon(Icons.share, color: AppColors.primary, size: 20),
            onPressed: () {}, // TODO: bagikan status pesanan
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
    'Dijemput Kurir',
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
  });
  final String name;
  final String plate;
  final double rating;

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
        onPressed: () {}, // TODO: buka chat / telepon kurir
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
                  'assets/images/rizky.png',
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
                      rating.toString(),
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
  const _CancelSection({required this.canCancel});
  final bool canCancel;

  @override
  Widget build(BuildContext context) {
    final color =
        canCancel ? AppColors.error : AppColors.error.withValues(alpha: 0.4);
    return Column(
      children: [
        InkWell(
          // TODO: OrderService.updateStatus(orderId, 'Dibatalkan')
          onTap: canCancel ? () {} : null,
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