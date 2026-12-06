import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Garis putus-putus pemisah di dalam kartu.
/// Dipakai bersama oleh layar Aktivitas, Pesanan Tiba, dan Ulasan.
class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dash = 5.0;
        const gap = 4.0;
        final count = (constraints.maxWidth / (dash + gap)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(width: dash, height: 1, color: AppColors.border),
          ),
        );
      },
    );
  }
}