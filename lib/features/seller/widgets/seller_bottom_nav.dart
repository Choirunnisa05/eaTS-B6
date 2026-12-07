import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Navigasi bawah penjual: Pesanan, Outlet, Akun.
/// Menu aktif diberi garis kecil di bawahnya, sesuai desain Figma.
class SellerBottomNav extends StatelessWidget {
  const SellerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.badgeCount = 0,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Jumlah pesanan masuk, tampil sebagai titik merah di ikon Pesanan.
  final int badgeCount;

  static const _items = [
    (icon: Icons.receipt_long, label: 'Pesanan'),
    (icon: Icons.storefront, label: 'Outlet'),
    (icon: Icons.person, label: 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: Color(0x0F1A237E))),
        boxShadow: [
          BoxShadow(color: Color(0x141A237E), blurRadius: 8, offset: Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: _NavItem(
                      icon: _items[i].icon,
                      label: _items[i].label,
                      selected: i == currentIndex,
                      showBadge: i == 0 && badgeCount > 0,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.showBadge,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Opacity(
      opacity: selected ? 1 : 0.5,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Badge(
            isLabelVisible: showBadge,
            smallSize: 8,
            backgroundColor: AppColors.error,
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
          ),
          const SizedBox(height: 6),
          Container(
            width: 24,
            height: 3,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
