import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/seller_menu.dart';
import '../utils/formatters.dart';
import 'menu_image.dart';
import 'seller_switch.dart';

/// Kartu satu menu di halaman Outlet: gambar, nama, harga, stok, toggle
/// tampilkan, tombol edit, dan pengatur stok (− / +).
class MenuItemCard extends StatelessWidget {
  const MenuItemCard({
    super.key,
    required this.menu,
    required this.onToggle,
    required this.onEdit,
    required this.onIncrement,
    required this.onDecrement,
  });

  final SellerMenu menu;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: menu.isAvailable ? 1 : 0.6,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0E6FF)),
          boxShadow: const [
            BoxShadow(color: Color(0x0D000000), blurRadius: 1, offset: Offset(0, 1)),
          ],
        ),
        child: Row(
          children: [
            MenuImage(imageUrl: menu.imageUrl, width: 48, height: 48),
            const SizedBox(width: 12),
            Expanded(child: _Info(menu: menu)),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                SellerSwitch(value: menu.isAvailable, onChanged: onToggle, scale: 0.6),
                const SizedBox(height: 4),
                _EditButton(onTap: onEdit),
                const SizedBox(height: 6),
                _StockStepper(
                  value: menu.stock,
                  onIncrement: onIncrement,
                  onDecrement: menu.stock > 0 ? onDecrement : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.menu});

  final SellerMenu menu;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final (Color statusColor, String statusText) = !menu.isAvailable
        ? (AppColors.textSecondary, 'Disembunyikan')
        : menu.isOutOfStock
            ? (AppColors.error, 'Habis')
            : (const Color(0xFF16A34A), 'Live');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          menu.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelLarge?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          formatRupiah(menu.price),
          style: textTheme.labelMedium?.copyWith(
            color: AppColors.secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.inventory_2, size: 12, color: AppColors.warning),
            const SizedBox(width: 6),
            Text('Stok:', style: textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(width: 6),
            Text(
              '${menu.stock}',
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                statusText,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EditButton extends StatelessWidget {
  const _EditButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Edit menu',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.textPrimary),
          ),
          child: const Icon(Icons.edit_outlined, size: 15, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _StockStepper extends StatelessWidget {
  const _StockStepper({
    required this.value,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int value;
  final VoidCallback onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3FF),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFC6C5D4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(icon: Icons.remove, tooltip: 'Kurangi stok', onTap: onDecrement),
          SizedBox(
            width: 30,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          _StepButton(icon: Icons.add, tooltip: 'Tambah stok', onTap: onIncrement),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 24,
          height: 26,
          child: Icon(
            icon,
            size: 14,
            color: onTap == null ? AppColors.textSecondary : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
