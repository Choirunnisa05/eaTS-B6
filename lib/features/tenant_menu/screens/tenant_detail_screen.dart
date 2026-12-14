import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../buyer/cart/models/cart_item.dart';
import '../../buyer/cart/providers/cart_provider.dart';
import '../../buyer/cart/screens/cart_screen.dart';
import '../models/menu_item.dart';
import '../models/tenant.dart';
import '../services/tenant_menu_service.dart';
import '../widgets/menu_list_section.dart';
import '../widgets/tenant_header.dart';

/// Halaman detail tenant. Menerima id tenant dari kartu warung di Beranda.
class TenantDetailScreen extends StatefulWidget {
  final String tenantId;

  const TenantDetailScreen({super.key, required this.tenantId});

  @override
  State<TenantDetailScreen> createState() => _TenantDetailScreenState();
}

class _TenantDetailScreenState extends State<TenantDetailScreen> {
  final _service = TenantMenuService();
  late Future<Tenant> _tenantFuture;

  @override
  void initState() {
    super.initState();
    _tenantFuture = _service.getTenantById(widget.tenantId);
  }

  // Dipakai tombol "Coba Lagi" untuk mengambil data ulang
  void _reload() {
    setState(() {
      _tenantFuture = _service.getTenantById(widget.tenantId);
    });
  }

  void _openCart() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
  }

  /// Menambahkan menu ke keranjang.
  /// Satu pesanan hanya boleh dari satu warung (aturan RPC checkout),
  /// jadi kalau keranjang berisi menu warung lain, pembeli diminta memilih.
  Future<void> _addToCart(Tenant tenant, MenuItem menu) async {
    final cart = context.read<CartProvider>();
    final otherTenant = cart.items.any((item) => item.tenantId != tenant.id);

    if (otherTenant) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Ganti isi keranjang?'),
          content: const Text(
            'Keranjangmu berisi menu dari warung lain. Satu pesanan hanya '
            'bisa dari satu warung. Kosongkan keranjang dan tambahkan menu ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ganti'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
      cart.clearCart();
    }

    cart.addItem(
      CartItem(
        menuId: menu.id,
        tenantId: tenant.id,
        name: menu.name,
        imageUrl: menu.imageUrl,
        price: menu.price.round(),
      ),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${menu.name} ditambahkan ke keranjang'),
          duration: const Duration(seconds: 2),
          action: SnackBarAction(label: 'Lihat', onPressed: _openCart),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    // Bar keranjang hanya untuk item dari warung yang sedang dibuka.
    final itemsHere =
        cart.items.where((item) => item.tenantId == widget.tenantId);
    final countHere = itemsHere.fold(0, (total, i) => total + i.quantity);
    final totalHere = itemsHere.fold(0, (total, i) => total + i.subtotal);

    return Scaffold(
      body: FutureBuilder<Tenant>(
        future: _tenantFuture,
        builder: (context, snapshot) {
          // 1. Sedang memuat
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Terjadi error
          if (snapshot.hasError) {
            return _ErrorView(
              message: snapshot.error is TenantNotFoundException
                  ? '${snapshot.error}'
                  : 'Periksa koneksi internetmu lalu coba lagi.',
              onRetry: _reload,
            );
          }

          // 3. Data berhasil didapat
          final tenant = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                TenantHeader(
                  tenant: tenant,
                  cartCount: cart.totalItems,
                  onCartPressed: _openCart,
                ),
                if (!tenant.isOpen)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.schedule, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Warung sedang tutup. Menu bisa dilihat, '
                            'tetapi belum bisa dipesan.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (tenant.description?.isNotEmpty == true)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Text(
                      tenant.description!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Menu Tersedia',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                MenuListSection(
                  tenantId: tenant.id,
                  tenantOpen: tenant.isOpen,
                  onAdd: (menu) => _addToCart(tenant, menu),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: countHere == 0
          ? null
          : _CartBar(count: countHere, total: totalHere, onTap: _openCart),
    );
  }
}

/// Bar bawah ringkasan keranjang untuk warung ini.
class _CartBar extends StatelessWidget {
  final int count;
  final int total;
  final VoidCallback onTap;

  const _CartBar({
    required this.count,
    required this.total,
    required this.onTap,
  });

  String _rupiah(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return 'Rp $buffer';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: ElevatedButton(
        onPressed: onTap,
        child: Row(
          children: [
            const Icon(Icons.shopping_cart, size: 20),
            const SizedBox(width: 8),
            Text('$count item'),
            const Spacer(),
            Text(_rupiah(total)),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward, size: 18),
          ],
        ),
      ),
    );
  }
}

/// Tampilan saat data gagal dimuat.
class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 56,
                color: AppColors.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Gagal memuat data warung',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Coba Lagi')),
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
