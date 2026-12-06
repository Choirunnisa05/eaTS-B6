
import 'package:flutter/material.dart';

import '../models/courier_order.dart';
import '../screens/courier_active_order_screen.dart';
import '../screens/courier_delivery_screen.dart';
import '../screens/courier_order_success_screen.dart';
import '../widgets/delivery_confirmation_dialog.dart';

class CourierDeliveryFlow {
  const CourierDeliveryFlow._();

  // Menjalankan simulasi pengantaran dari awal hingga selesai.
  // Tidak membaca atau mengubah database Supabase.
  static Future<void> start(
    BuildContext context, {
    required CourierOrder order,
    String buyerName = 'Pembeli',
  }) async {
    // STEP 1: Halaman pesanan aktif.
    final pickedUp = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CourierActiveOrderScreen(
          order: order,
          buyerName: buyerName,
          isPreview: true,
          onPickupConfirmed: () {
            Navigator.of(context).pop(true);
          },
        ),
      ),
    );

    if (!context.mounted || pickedUp != true) return;

    // STEP 2: Halaman menuju pemesan.
    final delivered = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CourierDeliveryScreen(
          order: order,
          buyerName: buyerName,
          onDeliveryRequested: () async {
            // STEP 3: Dialog konfirmasi serah terima.
            final confirmed =
                await DeliveryConfirmationDialog.show(
              context,
              deliveryAddress: order.deliveryAddress,
            );

            if (!context.mounted || !confirmed) return;

            // Menutup Delivery Screen setelah konfirmasi.
            Navigator.of(context).pop(true);
          },
        ),
      ),
    );

    if (!context.mounted || delivered != true) return;

    // STEP 4: Halaman pesanan selesai.
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CourierOrderSuccessScreen(
          order: order,
          buyerName: buyerName,
          onDone: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );

    // Setelah menekan Kirim Rating atau Lewati,
    // pengguna kembali ke Courier Home Screen.
  }
}
