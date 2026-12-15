import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/courier_order.dart';

class CourierActiveOrderScreen extends StatefulWidget {
  final CourierOrder order;
  final String buyerName;
  final bool isPreview;
  final bool isReadyForPickup;
  /// Dipanggil saat kurir menekan konfirmasi ambil pesanan.
  /// Bersifat async karena memperbarui status di Supabase.
  final Future<void> Function()? onPickupConfirmed;

  const CourierActiveOrderScreen({
    super.key,
    required this.order,
    this.buyerName = 'Pembeli',
    this.isPreview = false,
    this.isReadyForPickup = false,
    this.onPickupConfirmed,
  });

  @override
  State<CourierActiveOrderScreen> createState() =>
      _CourierActiveOrderScreenState();
}

class _CourierActiveOrderScreenState extends State<CourierActiveOrderScreen> {
  bool _pickupConfirmed = false;

  String _rupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $formatted';
  }

  bool get _canConfirmPickup {
    return !_pickupConfirmed && (widget.isPreview || widget.isReadyForPickup);
  }

  Future<void> _confirmPickup() async {
    if (!_canConfirmPickup) return;

    setState(() {
      _pickupConfirmed = true;
    });

    final callback = widget.onPickupConfirmed;
    if (callback != null) {
      await callback();
      // Kalau update gagal, halaman masih terbuka: aktifkan tombol lagi.
      if (mounted) setState(() => _pickupConfirmed = false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Simulasi: pesanan sudah diambil.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final order = widget.order;

    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('Pesanan Aktif'),
      ),

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // HEADER PESANAN
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pesanan Aktif', style: textTheme.titleLarge),
                            const SizedBox(height: 4),
                            Text(
                              '#${order.code}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _pickupConfirmed
                              ? 'Sudah Diambil'
                              : 'Menunggu Pickup',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (widget.isPreview) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Mode simulasi — tidak mengubah Supabase',
                      style: textTheme.bodySmall,
                    ),
                  ],

                  const SizedBox(height: 20),

                  // INFORMASI PEMBELI DAN PESANAN
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 25,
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
                                  Text(
                                    widget.buyerName,
                                    style: textTheme.titleMedium,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.phone_outlined,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.chat_bubble_outline,
                              color: AppColors.primary,
                            ),
                          ],
                        ),

                        const Divider(height: 32),

                        if (order.items.isEmpty)
                          Text(
                            'Detail makanan belum tersedia.',
                            style: textTheme.bodyMedium,
                          )
                        else
                          ...order.items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.menuName,
                                          style: textTheme.bodyMedium?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'x${item.quantity}',
                                          style: textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _rupiah(item.lineTotal),
                                    style: textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),

                        const SizedBox(height: 8),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Ongkos Kirim'),
                            Text(_rupiah(order.deliveryFee)),
                          ],
                        ),

                        const Divider(height: 30),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'TOTAL PEMBAYARAN',
                              style: textTheme.bodySmall,
                            ),
                            Text(
                              _rupiah(order.totalAmount),
                              style: textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // LOKASI PENJEMPUTAN DAN TUJUAN
                  _card(
                    child: Column(
                      children: [
                        _location(
                          icon: Icons.circle,
                          color: AppColors.primary,
                          label: 'AMBIL DI:',
                          value: '${order.tenantName} — ${order.pickupAddress}',
                        ),
                        const SizedBox(height: 28),
                        _location(
                          icon: Icons.location_on,
                          color: AppColors.success,
                          label: 'ANTAR KE:',
                          value: order.deliveryAddress,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

                  // TIMELINE
                  Row(
                    children: [
                      Container(
                        width: 5,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('Status Pesanan', style: textTheme.titleLarge),
                    ],
                  ),

                  const SizedBox(height: 20),

                  _timeline(
                    title: 'Pesanan Diterima Kurir',
                    subtitle: 'Kurir menerima tugas',
                    state: 2,
                    isLast: false,
                  ),

                  _timeline(
                    title: 'Penjual Menyiapkan Pesanan',
                    subtitle: _pickupConfirmed
                        ? 'Persiapan selesai'
                        : 'Menunggu pesanan siap...',
                    state: _pickupConfirmed ? 2 : 1,
                    isLast: false,
                  ),

                  _timeline(
                    title: 'Kurir Mengambil Pesanan',
                    subtitle: _pickupConfirmed ? 'Pesanan sudah diambil' : null,
                    state: _pickupConfirmed ? 2 : 0,
                    isLast: false,
                  ),

                  _timeline(
                    title: 'Pesanan Tiba di Tujuan',
                    state: 0,
                    isLast: true,
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),

            // TOMBOL KONFIRMASI PICKUP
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
                    _pickupConfirmed
                        ? 'Pesanan sudah diambil'
                        : _canConfirmPickup
                        ? 'Tekan setelah mengambil pesanan dari warung'
                        : 'Menunggu konfirmasi makanan siap dari penjual',
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _canConfirmPickup ? _confirmPickup : null,
                      icon: const Icon(Icons.inventory_2),
                      label: Text(
                        _pickupConfirmed
                            ? 'Sudah Diambil'
                            : 'Konfirmasi Sudah Diambil',
                      ),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }

  Widget _location({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.bodySmall),
              const SizedBox(height: 5),
              Text(
                value,
                style: theme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text('Lokasi peta belum tersedia', style: theme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  // state: 0 = belum, 1 = berlangsung, 2 = selesai
  Widget _timeline({
    required String title,
    String? subtitle,
    required int state,
    required bool isLast,
  }) {
    final completed = state == 2;
    final active = state == 1;

    final indicatorColor = completed
        ? AppColors.success
        : active
        ? AppColors.warning
        : AppColors.border;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 36,
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: completed || active
                      ? indicatorColor
                      : AppColors.surface,
                  border: Border.all(color: indicatorColor, width: 2),
                ),
                child: completed
                    ? const Icon(Icons.check, color: Colors.white, size: 17)
                    : active
                    ? const Icon(Icons.circle, color: Colors.white, size: 9)
                    : null,
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 64,
                  color: completed ? AppColors.success : AppColors.border,
                ),
            ],
          ),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: completed || active
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 5),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
