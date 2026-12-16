import 'package:flutter/material.dart';

import '../../../core/utils/order_status.dart';
import '../models/courier_order.dart';

class CourierOrderCard extends StatelessWidget {
  final CourierOrder order;

  const CourierOrderCard({super.key, required this.order});

  String formatRupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    return 'Rp$formatted';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(order.tenantName, style: textTheme.titleMedium),

            const SizedBox(height: 12),

            Text('Lokasi restoran: ${order.pickupAddress}'),

            const SizedBox(height: 6),

            Text('Tujuan: ${order.deliveryAddress}'),

            const SizedBox(height: 6),

            Text('Pemesan: ${order.buyerName}'),

            const SizedBox(height: 6),

            Text('Status: ${orderStatusLabel(order.status)}'),

            if (order.distanceText != null) ...[
              const SizedBox(height: 6),
              Text('Jarak: ${order.distanceText}'),
            ],

            const Divider(height: 24),

            Text('Detail Pesanan', style: textTheme.titleSmall),

            const SizedBox(height: 8),

            if (order.items.isEmpty)
              const Text('Detail makanan belum tersedia.')
            else
              ...order.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${item.quantity}x ${item.menuName}'),
                      ),
                      Text(formatRupiah(item.lineTotal)),
                    ],
                  ),
                ),
              ),

            const Divider(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Pembayaran'),
                Text(
                  formatRupiah(order.totalAmount),
                  style: textTheme.titleMedium,
                ),
              ],
            ),

            const SizedBox(height: 6),

            Text(
              'Ongkos kirim: ${formatRupiah(order.deliveryFee)}',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
