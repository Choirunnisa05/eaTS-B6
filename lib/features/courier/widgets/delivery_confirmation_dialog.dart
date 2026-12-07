import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class DeliveryConfirmationDialog extends StatelessWidget {
  final String deliveryAddress;

  const DeliveryConfirmationDialog({super.key, required this.deliveryAddress});

  static Future<bool> show(
    BuildContext context, {
    required String deliveryAddress,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          DeliveryConfirmationDialog(deliveryAddress: deliveryAddress),
    );

    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.all(24),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lightBlue,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: AppColors.primary,
                size: 38,
              ),
            ),

            const SizedBox(height: 18),

            Text(
              'Sudah Diserahkan?',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),

            const SizedBox(height: 10),

            Text(
              'Pastikan pesanan sudah diterima '
              'langsung oleh pembeli di titik antar.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),

            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(deliveryAddress, style: textTheme.bodySmall),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Ya, Sudah Diserahkan'),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Belum, Kembali'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
