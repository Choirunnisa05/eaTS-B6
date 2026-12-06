import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/dashed_divider.dart';
import 'review_screen.dart';

/// Warna teks gelap. Sama dengan yang dipakai di order_status_screen.dart.
/// Belum ada di AppColors (punya Kezia), jadi didefinisikan lokal dulu.
const _ink = Color(0xFF0F1235);

/// Warna khusus layar ini (belum ada di AppColors).
const _ratingText = Color(0xFFA66F00);

/// Layar "Pesanan Tiba!" + tombol konfirmasi sudah diterima.
/// Muncul setelah stepper di OrderStatusScreen mencapai tahap "Tiba di Titik".
class OrderArrivedScreen extends StatelessWidget {
  const OrderArrivedScreen({super.key});

  // ===== Data dummy, nanti diganti data dari Supabase (OrderService) =====
  // Nilainya sengaja sama dengan OrderStatusScreen supaya konsisten.
  static const String _courierName = 'Rizky';
  static const double _courierRating = 4.9;
  static const String _dropPoint = 'Lobby Gedung Informatika';
  static const num _deliveryFee = 5000;
  static const List<Map<String, dynamic>> _items = [
    {'name': 'Nasi Ayam Geprek', 'qty': 1, 'price': 15000},
    {'name': 'Es Teh', 'qty': 2, 'price': 2500},
  ];

  num get _subtotal => _items.fold<num>(
      0, (sum, i) => sum + (i['price'] as num) * (i['qty'] as int));
  num get _total => _subtotal + _deliveryFee;

  void _confirmReceived(BuildContext context) {
    // TODO: OrderService.updateStatus(orderId, 'Selesai')
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ReviewScreen()),
    );
  }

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
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                    child: Column(
                      children: [
                        const _ArrivalHero(),
                        const SizedBox(height: 12),
                        const _ArrivalTitle(point: _dropPoint),
                        const SizedBox(height: 28),
                        _SummaryCard(
                          courierName: _courierName,
                          courierRating: _courierRating,
                          items: _items,
                          deliveryFee: _deliveryFee,
                          total: _total,
                        ),
                        const SizedBox(height: 20),
                        const _RatingHint(),
                      ],
                    ),
                  ),
                ),
                _BottomActions(onConfirm: () => _confirmReceived(context)),
              ],
            ),
          ),
        ),
      ),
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
                      courierRating.toString(),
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
  final VoidCallback onConfirm;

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
            onPressed: () {}, // TODO: buka halaman bantuan / dukungan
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