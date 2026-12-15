import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/courier_order.dart';

class CourierDeliveryScreen extends StatelessWidget {
  final CourierOrder order;
  final String buyerName;
  final VoidCallback? onDeliveryRequested;

  const CourierDeliveryScreen({
    super.key,
    required this.order,
    this.buyerName = 'Pembeli',
    this.onDeliveryRequested,
  });

  String _rupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    return 'Rp $formatted';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Menuju Pemesan'),
        backgroundColor: AppColors.surface,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // STATUS PERJALANAN
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delivery_dining,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'SEDANG MENGANTAR',
                            style: textTheme.titleSmall?.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // AREA PETA
                  Container(
                    height: 220,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.map_outlined,
                          size: 56,
                          color: AppColors.primary,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Peta Perjalanan',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Peta dan GPS belum terhubung',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // DETAIL PENGANTARAN
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Detail Pengantaran',
                              style: textTheme.titleMedium,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lightBlue,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'AKTIF',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'ID Pesanan: ${order.code}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),

                        const SizedBox(height: 18),

                        // TUJUAN PENGIRIMAN
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'TUJUAN PENGIRIMAN',
                                      style: textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      order.deliveryAddress,
                                      style: textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 22),

                        // TIMELINE
                        _timeline(
                          context,
                          title: 'Pesanan Diterima Kurir',
                          subtitle: 'Selesai',
                          completed: true,
                          active: false,
                          last: false,
                        ),

                        _timeline(
                          context,
                          title: 'Penjual Menyiapkan Pesanan',
                          subtitle: 'Selesai',
                          completed: true,
                          active: false,
                          last: false,
                        ),

                        _timeline(
                          context,
                          title: 'Kurir Mengambil Pesanan',
                          subtitle: 'Pesanan sudah diambil',
                          completed: true,
                          active: false,
                          last: false,
                        ),

                        _timeline(
                          context,
                          title: 'Kurir Sedang Mengantar',
                          subtitle: 'Sedang menuju lokasi pembeli',
                          completed: false,
                          active: true,
                          last: false,
                        ),

                        _timeline(
                          context,
                          title: 'Pesanan Tiba di Tujuan',
                          subtitle: 'Belum selesai',
                          completed: false,
                          active: false,
                          last: true,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // INFORMASI PEMBELI
                  _card(
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 23,
                          backgroundColor: AppColors.lightBlue,
                          child: Icon(
                            Icons.person_outline,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('PEMBELI', style: textTheme.bodySmall),
                              const SizedBox(height: 4),
                              Text(buyerName, style: textTheme.titleMedium),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  _card(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Ongkos Kirim'),
                        Text(
                          _rupiah(order.deliveryFee),
                          style: textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),

            // TOMBOL KONFIRMASI PENGANTARAN
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Tekan setelah pesanan diserahkan '
                    'kepada pembeli',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall,
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: onDeliveryRequested,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Konfirmasi Pesanan Terkirim'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }

  Widget _timeline(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool completed,
    required bool active,
    required bool last,
  }) {
    final color = completed
        ? AppColors.primary
        : active
        ? AppColors.warning
        : AppColors.border;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 32,
          child: Column(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: completed || active ? color : AppColors.surface,
                  border: Border.all(color: color, width: 2),
                ),
                child: completed
                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                    : active
                    ? const Icon(Icons.circle, size: 7, color: Colors.white)
                    : null,
              ),
              if (!last)
                Container(
                  width: 2,
                  height: 48,
                  color: completed ? AppColors.primary : AppColors.border,
                ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: completed || active
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
