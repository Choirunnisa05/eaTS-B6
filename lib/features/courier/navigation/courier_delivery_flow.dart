import 'package:flutter/material.dart';

import '../models/courier_order.dart';
import '../screens/courier_active_order_screen.dart';
import '../screens/courier_delivery_screen.dart';
import '../screens/courier_order_success_screen.dart';
import '../services/courier_order_service.dart';
import '../widgets/delivery_confirmation_dialog.dart';

class CourierDeliveryFlow {
  const CourierDeliveryFlow._();

  /// Menjalankan pengantaran dari pesanan aktif sampai selesai, sambil
  /// memperbarui status di Supabase:
  ///   Ambil pesanan  -> on_delivery
  ///   Serah terima   -> delivered
  ///
  /// Kalau pesanan sudah diambil (status on_delivery), alur langsung
  /// lanjut ke halaman menuju pemesan.
  static Future<void> start(
    BuildContext context, {
    required CourierOrder order,
    CourierOrderService? service,
  }) async {
    final orders = service ?? CourierOrderService();
    final buyerName = order.buyerName;

    // STEP 1: Halaman pesanan aktif (ambil makanan di warung).
    if (!order.isPickedUp) {
      final pickedUp = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (pageContext) => CourierActiveOrderScreen(
            order: order,
            buyerName: buyerName,
            isReadyForPickup: true,
            onPickupConfirmed: () async {
              final ok = await _run(pageContext, () => orders.markPickedUp(order.id));
              if (ok && pageContext.mounted) Navigator.of(pageContext).pop(true);
            },
          ),
        ),
      );

      if (!context.mounted || pickedUp != true) return;
    }

    // STEP 2: Halaman menuju pemesan.
    final delivered = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (pageContext) => CourierDeliveryScreen(
          order: order,
          buyerName: buyerName,
          onDeliveryRequested: () async {
            // STEP 3: Dialog konfirmasi serah terima.
            final confirmed = await DeliveryConfirmationDialog.show(
              pageContext,
              deliveryAddress: order.deliveryAddress,
            );

            if (!pageContext.mounted || !confirmed) return;

            final ok =
                await _run(pageContext, () => orders.markDelivered(order.id));
            if (ok && pageContext.mounted) Navigator.of(pageContext).pop(true);
          },
        ),
      ),
    );

    if (!context.mounted || delivered != true) return;

    // STEP 4: Halaman pesanan selesai.
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (pageContext) => CourierOrderSuccessScreen(
          order: order,
          buyerName: buyerName,
          onDone: () {
            Navigator.of(pageContext).pop();
          },
        ),
      ),
    );

    // Setelah menekan Kirim Rating atau Lewati,
    // pengguna kembali ke Courier Home Screen.
  }

  /// Menjalankan update status dan menampilkan pesan kalau gagal.
  static Future<bool> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui status: $e')),
        );
      }
      return false;
    }
  }
}
