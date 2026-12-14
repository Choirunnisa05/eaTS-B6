import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/menu_item.dart';

/// Mengubah angka 15000 menjadi teks "Rp 15.000".
String _formatRupiah(double value) {
  final digits = value.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    // Tambahkan titik setiap 3 digit dari belakang
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return 'Rp $buffer';
}

/// Kartu satu menu: foto, nama, deskripsi, harga, stok, dan tombol tambah.
class MenuCard extends StatelessWidget {
  final MenuItem menu;

  /// Dipanggil saat tombol tambah ditekan. Null = tombol nonaktif
  /// (misalnya warung sedang tutup).
  final VoidCallback? onAdd;

  /// Jumlah porsi menu ini yang sudah ada di keranjang.
  final int quantityInCart;

  const MenuCard({
    super.key,
    required this.menu,
    this.onAdd,
    this.quantityInCart = 0,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // Menu hanya bisa dipesan kalau tersedia DAN stoknya masih ada
    final canOrder = menu.canOrder;
    // Jangan biarkan jumlah di keranjang melebihi stok
    final canAddMore = canOrder && quantityInCart < menu.stock;

    // Card mengikuti cardTheme dari Global Theme (putih, sudut 16).
    // margin dibuat 0 supaya jarak antar-kartu tetap diatur oleh daftar menu.
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImage(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  if (menu.description != null && menu.description!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        menu.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(_formatRupiah(menu.price), style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    canOrder
                        ? 'Stok Tersedia: ${menu.stock} Porsi'
                            '${quantityInCart > 0 ? ' · $quantityInCart di keranjang' : ''}'
                        : 'Habis',
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: canOrder ? AppColors.textPrimary : AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Tombol tambah. Kalau onPressed bernilai null, tombol otomatis nonaktif.
            // Warnanya otomatis diambil dari tema (primary).
            IconButton.filled(
              onPressed: canAddMore ? onAdd : null,
              icon: const Icon(Icons.add, size: 18),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    final url = menu.imageUrl;

    Widget placeholder() => Container(
      width: 72,
      height: 72,
      color: AppColors.lightBlue,
      child: const Icon(Icons.fastfood, color: AppColors.primary),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: (url == null || url.isEmpty)
          ? placeholder()
          : Image.network(
              url,
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => placeholder(),
            ),
    );
  }
}