import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/dashed_divider.dart';
import '../services/order_service.dart';
import 'review_screen.dart';

/// Warna teks gelap. Sama dengan yang dipakai di order_status_screen.dart.
/// Belum ada di AppColors (punya Kezia), jadi didefinisikan lokal dulu.
const _ink = AppColors.primary;

/// Warna khusus layar ini (belum ada di AppColors).
const _ratingText = Color(0xFFA66F00);

/// Layar "Pesanan Tiba!" + tombol konfirmasi sudah diterima.
/// Dibuka dari OrderStatusScreen saat pesanan sedang diantar kurir.
class OrderArrivedScreen extends StatefulWidget {
  const OrderArrivedScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<OrderArrivedScreen> createState() => _OrderArrivedScreenState();
}

class _OrderArrivedScreenState extends State<OrderArrivedScreen> {
  final _service = OrderService();
  late Future<BuyerOrder?> _future;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _service.getOrderById(widget.orderId);
  }

  Future<void> _confirmReceived(BuyerOrder order) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _service.confirmReceived(order.id);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ReviewScreen(orderId: order.id)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengonfirmasi pesanan: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BuyerOrder?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final order = snapshot.data;
        if (order == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Pesanan tidak ditemukan.')),
          );
        }
        return Scaffold(
          body: SafeArea(
            child: Center(
              // Dibatasi lebarnya supaya di Chrome tampil seperti layar HP.
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                        child: Column(
                          children: [
                            const _ArrivalHero(),
                            const SizedBox(height: 12),
                            _ArrivalTitle(point: order.deliveryAddress ?? '-'),
                            const SizedBox(height: 28),
                            _SummaryCard(
                              courierName: order.courierName ?? 'Kurir eaTS',
                              courierRating: 0,
                              items: [
                                for (final item in order.items)
                                  {
                                    'name': item.name,
                                    'qty': item.quantity,
                                    'price': item.unitPrice,
                                  },
                              ],
                              deliveryFee: order.deliveryFee,
                              total: order.totalAmount,
                            ),
                            const SizedBox(height: 20),
                            const _RatingHint(),
                          ],
                        ),
                      ),
                    ),
                    _BottomActions(
                      onConfirm: _busy ? null : () => _confirmReceived(order),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Gambar di bagian atas: hanya border.png (lingkaran putih + ikon hadiah).
/// Ukuran dan posisinya mengikuti Figma: lingkaran putih sekitar 32 px,
/// sedikit di kanan tengah, di dalam area setinggi 190.
class _ArrivalHero extends StatelessWidget {
  const _ArrivalHero();

  // border.png berukuran 224x224 dengan lingkaran putih 128 px di dalamnya.
  // Ditampilkan 56x56 supaya lingkaran putihnya sekitar 32 px seperti Figma.
  static const double _imageSize = 56;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 190,
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 22),
          child: Transform.translate(
            offset: const Offset(55, 0), // geser ke kanan dari tengah
            child: Image.asset(
              'assets/images/border.png',
              width: _imageSize,
              height: _imageSize,
              fit: BoxFit.contain,
              // Kalau gambar gagal dimuat, tampilkan ikon hadiah sederhana.
              errorBuilder: (context, error, stackTrace) => const SizedBox(
                width: _imageSize,
                height: _imageSize,
                child: Icon(Icons.card_giftcard_rounded,
                    size: 28, color: AppColors.primary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Judul "Pesanan Tiba!" + petunjuk lokasi pengambilan.
class _ArrivalTitle extends StatelessWidget {
  const _ArrivalTitle({required this.point});
  final String point;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          'Pesanan Tiba!',
          textAlign: TextAlign.center,
          style: textTheme.headlineLarge?.copyWith(
            fontSize: 36,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
            children: [
              const TextSpan(text: 'Silakan ambil pesanan Anda di '),
              TextSpan(
                text: point,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Kartu ringkasan: kurir, daftar item, biaya, dan total.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.courierName,
    required this.courierRating,
    required this.items,
    required this.deliveryFee,
    required this.total,
  });

  final String courierName;
  final double courierRating;
  final List<Map<String, dynamic>> items;
  final num deliveryFee;
  final num total;

  Widget _line(BuildContext context, String left, String right) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            left,
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            right,
            style: textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      radius: 24,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Baris kurir.
          Row(
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/images/rizky.png',
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  // Kalau gambar gagal dimuat, tampilkan ikon orang.
                  errorBuilder: (context, error, stackTrace) =>
                      const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.lightBlue,
                    child: Icon(Icons.person,
                        size: 32, color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KURIR',
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      courierName,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star,
                        size: 18, color: AppColors.warning),
                    const SizedBox(width: 4),
                    Text(
                      // Belum ada tabel rating kurir: 0 berarti kurir baru.
                      courierRating > 0
                          ? courierRating.toStringAsFixed(1)
                          : 'Baru',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: _ratingText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          // Daftar item + biaya pengantaran.
          for (final item in items)
            _line(
              context,
              '${item['qty']}× ${item['name']}',
              formatRupiah((item['price'] as num) * (item['qty'] as int)),
            ),
          _line(context, 'Biaya Pengantaran', formatRupiah(deliveryFee)),
          const SizedBox(height: 18),
          const DashedDivider(),
          const SizedBox(height: 18),
          // Total.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Total Pesanan',
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                formatRupiah(total),
                style: textTheme.headlineMedium?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kotak pengingat untuk memberi rating setelah konfirmasi.
class _RatingHint extends StatelessWidget {
  const _RatingHint();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lightBlue.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
            ),
            child: const Icon(Icons.favorite,
                size: 26, color: AppColors.error),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gimana makanannya?',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Kasih rating setelah konfirmasi ya!',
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

/// Tombol konfirmasi + tautan bantuan, menempel di bagian bawah layar.
class _BottomActions extends StatelessWidget {
  const _BottomActions({required this.onConfirm});

  /// Null saat sedang menyimpan (tombol nonaktif).
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: onConfirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textWhite,
              minimumSize: const Size.fromHeight(64),
              elevation: 8,
              shadowColor: AppColors.primary.withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Konfirmasi Sudah Diterima',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SizedBox(width: 12),
                Icon(Icons.arrow_forward, size: 22),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Hubungi penjual atau kurir lewat nomor di profilnya.'),
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            icon: const Icon(Icons.help, size: 22),
            label: const Text(
              'Ada masalah? Hubungi Dukungan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}