import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/courier_order.dart';
import 'rejection_confirmation_dialog.dart';

// Keputusan kurir terhadap penawaran pesanan
enum CourierOfferDecision { accepted, rejected, expired }

class NewOrderBottomSheet extends StatefulWidget {
  final CourierOrder order;
  final bool isSimulation;

  const NewOrderBottomSheet({
    super.key,
    required this.order,
    this.isSimulation = false,
  });

  // Data contoh untuk mempertahankan simulasi sebelumnya
  static const CourierOrder sampleOrder = CourierOrder(
    id: 'simulation-order-001',
    status: 'confirmed',
    tenantName: 'Warung Bu Sari',
    pickupAddress: 'Kantin Pusat ITS',
    deliveryAddress: 'Gedung Informatika ITS',
    deliveryFee: 5000,
    totalAmount: 35000,
    items: [
      CourierOrderItem(
        menuName: 'Nasi Goreng Ayam',
        quantity: 1,
        unitPrice: 25000,
        lineTotal: 25000,
      ),
      CourierOrderItem(
        menuName: 'Es Teh Manis',
        quantity: 1,
        unitPrice: 5000,
        lineTotal: 5000,
      ),
    ],
  );

  // Menampilkan Bottom Sheet.
  // Jika order tidak diberikan, gunakan data simulasi.
  static Future<CourierOfferDecision?> show(
    BuildContext context, {
    CourierOrder? order,
  }) {
    return showModalBottomSheet<CourierOfferDecision>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => NewOrderBottomSheet(
        order: order ?? sampleOrder,
        isSimulation: order == null,
      ),
    );
  }

  @override
  State<NewOrderBottomSheet> createState() => _NewOrderBottomSheetState();
}

class _NewOrderBottomSheetState extends State<NewOrderBottomSheet> {
  static const int initialSeconds = 22;

  int remainingSeconds = initialSeconds;
  Timer? _countdownTimer;
  bool _isFinishing = false;

  String _formatRupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    return 'Rp$formatted';
  }

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  // Menjalankan countdown penawaran
  void _startCountdown() {
    _countdownTimer?.cancel();

    if (_isFinishing || remainingSeconds <= 0) return;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isFinishing) {
        timer.cancel();
        return;
      }

      if (remainingSeconds <= 1) {
        setState(() {
          remainingSeconds = 0;
        });

        _finish(CourierOfferDecision.expired);
      } else {
        setState(() {
          remainingSeconds--;
        });
      }
    });
  }

  // Mengakhiri penawaran dan mengembalikan keputusan
  void _finish(CourierOfferDecision decision) {
    if (_isFinishing || !mounted) return;

    _isFinishing = true;
    _countdownTimer?.cancel();

    Navigator.of(context).pop(decision);
  }

  // Membuka dialog konfirmasi penolakan
  Future<void> _rejectOrder() async {
    if (_isFinishing) return;

    // Jeda countdown selama dialog terbuka
    _countdownTimer?.cancel();

    final reason = await RejectionConfirmationDialog.show(context);

    if (!mounted || _isFinishing) return;

    if (reason == null) {
      // Kurir membatalkan penolakan
      _startCountdown();
      return;
    }

    // Alasan telah divalidasi oleh dialog.
    // Belum disimpan ke database.
    _finish(CourierOfferDecision.rejected);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final order = widget.order;

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HANDLE BOTTOM SHEET
                  Center(
                    child: Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // HEADER DAN COUNTDOWN
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '🔔 Pesanan Baru!',
                              style: textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.isSimulation
                                  ? 'Simulasi penawaran pesanan'
                                  : 'Ambil segera sebelum waktu habis',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),

                      SizedBox(
                        width: 54,
                        height: 54,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: CircularProgressIndicator(
                                value: remainingSeconds / initialSeconds,
                                strokeWidth: 4,
                                backgroundColor: AppColors.lightBlue,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.warning,
                                ),
                              ),
                            ),
                            Text(
                              '${remainingSeconds}s',
                              style: textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // INFORMASI PESANAN
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // LOKASI RESTORAN
                        _locationRow(
                          context,
                          label: 'RESTO / KANTIN',
                          value: '${order.tenantName} — ${order.pickupAddress}',
                          icon: Icons.storefront,
                          color: AppColors.primary,
                        ),

                        const SizedBox(height: 16),

                        // TUJUAN PENGANTARAN
                        _locationRow(
                          context,
                          label: 'TUJUAN ANTAR',
                          value: order.deliveryAddress,
                          icon: Icons.location_on,
                          color: AppColors.success,
                        ),

                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 12),

                        // DAFTAR MAKANAN
                        Text('PESANAN', style: textTheme.bodySmall),

                        const SizedBox(height: 6),

                        if (order.items.isEmpty)
                          Text(
                            'Detail makanan belum tersedia.',
                            style: textTheme.bodyMedium,
                          )
                        else
                          ...order.items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.quantity}x ${item.menuName}',
                                      style: textTheme.bodyMedium,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _formatRupiah(item.lineTotal),
                                    style: textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),

                        const SizedBox(height: 18),

                        // JARAK DAN ONGKOS KIRIM
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'JARAK & ESTIMASI',
                                    style: textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.isSimulation
                                        ? '±350 m · ±5 menit (simulasi)'
                                        : order.distanceText ??
                                            'Lokasi warung belum diatur',
                                    style: textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 12),

                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'ONGKOS KIRIM',
                                  style: textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatRupiah(order.deliveryFee),
                                  style: textTheme.titleMedium?.copyWith(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // TOMBOL TERIMA PESANAN
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isFinishing
                          ? null
                          : () => _finish(CourierOfferDecision.accepted),
                      child: const Text('Terima Pesanan'),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // TOMBOL TOLAK PESANAN
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _isFinishing ? null : _rejectOrder,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Tolak'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // REUSABLE WIDGET INFORMASI LOKASI
  Widget _locationRow(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 22),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: textTheme.bodySmall),

              const SizedBox(height: 4),

              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
