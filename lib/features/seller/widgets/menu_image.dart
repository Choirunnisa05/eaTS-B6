import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Gambar menu/warung dari URL, dengan placeholder kalau belum ada gambar
/// atau gambar gagal dimuat.
class MenuImage extends StatelessWidget {
  const MenuImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = 8,
    this.placeholderIcon = Icons.restaurant,
  });

  final String? imageUrl;
  final double? width;
  final double? height;
  final double borderRadius;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: AppColors.lightBlue,
      child: Center(
        child: Icon(placeholderIcon, color: AppColors.textSecondary),
      ),
    );

    final url = imageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: (url == null || url.isEmpty)
            ? placeholder
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => placeholder,
              ),
      ),
    );
  }
}
