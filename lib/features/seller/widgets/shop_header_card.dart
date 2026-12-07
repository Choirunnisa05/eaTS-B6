import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/seller_tenant.dart';
import 'menu_image.dart';

/// Kartu profil warung di halaman Outlet: foto, nama, lokasi, rating,
/// kategori, dan tombol Edit.
class ShopHeaderCard extends StatelessWidget {
  const ShopHeaderCard({
    super.key,
    required this.tenant,
    required this.categories,
    this.onEdit,
    this.onPhotoTap,
  });

  final SellerTenant tenant;
  final List<String> categories;
  final VoidCallback? onEdit;
  final VoidCallback? onPhotoTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0x171A237E), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onPhotoTap,
            child: SizedBox(
              height: 160,
              child: (tenant.imageUrl ?? '').isEmpty
                  ? const _PhotoPlaceholder()
                  : MenuImage(imageUrl: tenant.imageUrl, borderRadius: 0),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tenant.name,
                            style: textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on, size: 14, color: AppColors.textSecondary),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(tenant.address, style: textTheme.bodySmall),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, size: 18, color: AppColors.warning),
                              const SizedBox(width: 2),
                              Text(
                                tenant.rating.toStringAsFixed(1),
                                style: textTheme.labelLarge?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text('(${tenant.reviewCount} ulasan)', style: textTheme.bodySmall),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: onEdit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary, width: 2),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      child: const Text('Edit'),
                    ),
                  ],
                ),
                if (categories.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: _buildCategoryChips(textTheme),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCategoryChips(TextTheme textTheme) {
    final widgets = <Widget>[];
    for (var i = 0; i < categories.length; i++) {
      if (i > 0) {
        widgets.add(Text('·', style: textTheme.bodySmall));
      }
      widgets.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F2FD),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            categories[i],
            style: textTheme.labelMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }
    return widgets;
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ColoredBox(
      color: const Color(0xFFE8EDF5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: Color(0x141A237E),
            child: Icon(Icons.camera_alt, size: 20, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            'Foto Warung',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Tap untuk ubah foto',
            style: textTheme.bodySmall?.copyWith(color: const Color(0xFF9CA3AF)),
          ),
        ],
      ),
    );
  }
}
