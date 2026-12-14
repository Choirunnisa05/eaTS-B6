import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/tenant.dart';

/// Banner bagian atas halaman detail tenant.
class TenantHeader extends StatelessWidget {
  final Tenant tenant;

  /// Jumlah item di keranjang (ditampilkan sebagai badge).
  final int cartCount;

  /// Membuka halaman keranjang.
  final VoidCallback? onCartPressed;

  const TenantHeader({
    super.key,
    required this.tenant,
    this.cartCount = 0,
    this.onCartPressed,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // Putih agak transparan untuk teks pendukung (alamat dan ikon lokasi)
    final subtleWhite = AppColors.textWhite.withValues(alpha: 0.7);

    return SizedBox(
      height: 240,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Foto banner (atau gambar pengganti kalau kosong)
          _buildImage(),

          // 2. Lapisan gelap tipis supaya teks putih mudah dibaca
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black38, Colors.transparent, Colors.black87],
                stops: [0.0, 0.4, 1.0],
              ),
            ),
          ),

          // 3. Tombol kembali dan keranjang di atas
          Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(
                        Icons.arrow_back,
                        color: AppColors.textWhite,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: onCartPressed,
                      tooltip: 'Keranjang',
                      icon: Badge(
                        isLabelVisible: cartCount > 0,
                        label: Text('$cartCount'),
                        child: const Icon(
                          Icons.shopping_cart_outlined,
                          color: AppColors.textWhite,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Badge, nama, dan alamat di bagian bawah banner
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildStatusBadge(textTheme),
                const SizedBox(height: 8),
                Text(
                  tenant.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.textWhite,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: subtleWhite,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        tenant.address?.isNotEmpty == true
                            ? tenant.address!
                            : 'Alamat belum diisi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: subtleWhite,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    final url = tenant.imageUrl;
    if (url == null || url.isEmpty) return _buildPlaceholder();

    return Image.network(
      url,
      fit: BoxFit.cover,
      // Kalau gambar gagal dimuat, tampilkan gambar pengganti
      errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.lightBlue,
      child: const Center(
        child: Icon(Icons.storefront, size: 64, color: AppColors.primary),
      ),
    );
  }

  Widget _buildStatusBadge(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tenant.isOpen ? AppColors.success : AppColors.textSecondary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        tenant.isOpen ? 'BUKA' : 'TUTUP',
        style: textTheme.bodySmall?.copyWith(
          color: AppColors.textWhite,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}