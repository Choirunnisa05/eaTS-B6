import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Switch hijau-putih sesuai desain (dipakai status warung dan kartu menu).
class SellerSwitch extends StatelessWidget {
  const SellerSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AppColors.success,
    this.scale = 1,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color activeColor;

  /// Perkecil switch (misalnya 0.75 di kartu menu).
  final double scale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40 * scale,
      width: 60 * scale,
      child: FittedBox(
        child: Switch(
          value: value,
          onChanged: onChanged,
          thumbColor: const WidgetStatePropertyAll(Colors.white),
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          trackColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? activeColor
                : const Color(0xFFD1D5DB),
          ),
        ),
      ),
    );
  }
}
