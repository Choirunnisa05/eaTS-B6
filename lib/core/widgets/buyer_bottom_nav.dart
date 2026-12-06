import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Navbar bawah untuk peran Pembeli.
/// currentIndex: 0 Jelajahi, 1 Aktivitas, 2 Promo, 3 Akun.
class BuyerBottomNav extends StatelessWidget {
  const BuyerBottomNav({super.key, required this.currentIndex, this.onTap});

  final int currentIndex;
  final ValueChanged<int>? onTap;

  static const _items = [
    (Icons.home_rounded, 'Jelajahi'),
    (Icons.receipt_long_rounded, 'Aktivitas'),
    (Icons.confirmation_number_rounded, 'Promo'),
    (Icons.person_rounded, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    final inactive = AppColors.textSecondary.withValues(alpha: 0.55);
    return Material(
      color: AppColors.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: InkWell(
                        onTap: () => onTap?.call(i), // TODO: pindah tab
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _items[i].$1,
                              size: 28,
                              color: i == currentIndex
                                  ? AppColors.primary
                                  : inactive,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _items[i].$2,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontSize: 11,
                                    fontWeight: i == currentIndex
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: i == currentIndex
                                        ? AppColors.primary
                                        : inactive,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 24,
                              height: 4,
                              decoration: BoxDecoration(
                                color: i == currentIndex
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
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