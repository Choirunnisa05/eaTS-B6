import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/seller_order.dart';
import '../utils/formatters.dart';

/// Warna label status pesanan.
({Color background, Color foreground}) orderStatusColors(OrderStatus status) {
  switch (status) {
    case OrderStatus.masuk:
      return (background: const Color(0xFFFFC107), foreground: AppColors.textPrimary);
    case OrderStatus.diproses:
      return (background: const Color(0xFFE3F2FD), foreground: AppColors.textPrimary);
    case OrderStatus.siap:
    case OrderStatus.dijemput:
    case OrderStatus.tiba:
      return (background: const Color(0xFFE8F5E9), foreground: const Color(0xFF2E7D32));
    case OrderStatus.selesai:
      return (background: const Color(0xFFEEF0FC), foreground: AppColors.textSecondary);
    case OrderStatus.dibatalkan:
      return (background: const Color(0xFFFFEBEE), foreground: const Color(0xFFC62828));
  }
}

/// Kartu pesanan lengkap (laporan Bab 2.2.7.2): nomor, status, pembeli, jam,
/// daftar menu, total, dan tombol aksi sesuai status.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    this.onAccept,
    this.onReject,
    this.onMarkReady,
    this.isBusy = false,
  });

  final SellerOrder order;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback? onMarkReady;

  /// True saat perubahan status sedang disimpan (tombol dinonaktifkan).
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusColors = orderStatusColors(order.status);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0x141A237E), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Nomor pesanan + status
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    order.displayCode,
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColors.background,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    order.status.label,
                    style: textTheme.labelSmall?.copyWith(
                      color: statusColors.foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Pembeli + jam
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 14,
                  backgroundColor: Color(0x141A237E),
                  child: Icon(Icons.person, size: 14, color: AppColors.textPrimary),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.buyerName,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(Icons.schedule, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(formatJam(order.createdAt), style: textTheme.bodySmall),
              ],
            ),
          ),
          // Metode pengambilan
          Padding(
            padding: const EdgeInsets.fromLTRB(52, 0, 16, 12),
            child: Text(
              order.isDelivery ? 'Diantar ke ${order.deliveryAddress}' : 'Ambil sendiri (self-pickup)',
              style: textTheme.bodySmall,
            ),
          ),
          const _CardDivider(),
          // Daftar menu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                for (final item in order.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF90CAF9),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.menuName,
                            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                          ),
                        ),
                        Text(
                          '× ${item.quantity}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                if ((order.deliveryNotes ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.sticky_note_2_outlined, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text('Catatan: ${order.deliveryNotes}', style: textTheme.bodySmall),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const _CardDivider(),
          // Total
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Total',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  formatRupiah(order.totalAmount),
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          _buildActions(context),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    final buttonText = textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700);

    switch (order.status) {
      case OrderStatus.masuk:
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: isBusy ? null : onAccept,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(60),
                    shape: buttonShape,
                    textStyle: buttonText,
                  ),
                  child: const Text('Terima\nPesanan', textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  onPressed: isBusy ? null : onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE53935),
                    side: const BorderSide(color: Color(0xFFE53935), width: 2),
                    minimumSize: const Size.fromHeight(60),
                    shape: buttonShape,
                    textStyle: buttonText,
                  ),
                  child: const Text('Tolak'),
                ),
              ),
            ],
          ),
        );
      case OrderStatus.diproses:
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: FilledButton.icon(
            onPressed: isBusy ? null : onMarkReady,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Tandai Siap'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              minimumSize: const Size.fromHeight(48),
              shape: buttonShape,
              textStyle: buttonText,
            ),
          ),
        );
      case OrderStatus.siap:
      case OrderStatus.dijemput:
      case OrderStatus.tiba:
        final info = switch (order.status) {
          OrderStatus.dijemput => 'Sedang diantar kurir',
          OrderStatus.tiba => 'Sudah tiba di titik antar',
          _ => order.isDelivery ? 'Menunggu dijemput kurir' : 'Menunggu diambil pembeli',
        };
        return _InfoBanner(icon: Icons.delivery_dining, text: info);
      case OrderStatus.selesai:
      case OrderStatus.dibatalkan:
        return const SizedBox(height: 4);
    }
  }
}

/// Kartu ringkas untuk pesanan berikutnya. Bisa diketuk untuk membuka detail.
class OrderSummaryTile extends StatelessWidget {
  const OrderSummaryTile({super.key, required this.order, required this.onTap});

  final SellerOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusColors = orderStatusColors(order.status);
    final statusTextColor = order.status == OrderStatus.masuk
        ? const Color(0xFFFFC107)
        : statusColors.foreground;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      shadowColor: const Color(0x0F1A237E),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.background,
                child: Icon(Icons.receipt_long, size: 18, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.displayCode,
                      style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text.rich(
                      TextSpan(
                        text: '${order.buyerName} · ${formatJam(order.createdAt)} · ',
                        children: [
                          TextSpan(
                            text: order.status.label,
                            style: TextStyle(color: statusTextColor, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      style: textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: Color(0x0F1A237E));
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF2E7D32)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF2E7D32),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
