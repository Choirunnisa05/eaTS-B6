import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class RejectionFeedbackScreen extends StatelessWidget {
  const RejectionFeedbackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // REJECTION FEEDBACK ICON
                  Container(
                    width: 110,
                    height: 110,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.error_outline_rounded,
                      size: 64,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // FEEDBACK TITLE
                  Text(
                    'Pesanan Ditolak',
                    style: textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 12),

                  // FEEDBACK DESCRIPTION
                  Text(
                    'Kamu telah menolak pesanan ini. '
                    'Pesanan akan dialihkan ke kurir lain '
                    'yang tersedia.',
                    style: textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Tetap aktifkan status online untuk '
                    'menerima penawaran pesanan berikutnya.',
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 32),

                  // BACK TO COURIER HOME
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      child: const Text('Kembali ke Beranda'),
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
}
