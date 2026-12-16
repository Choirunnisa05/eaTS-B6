import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../models/seller_menu.dart';
import '../providers/seller_provider.dart';
import '../widgets/menu_item_card.dart';
import '../widgets/shop_header_card.dart';
import 'menu_form_screen.dart';
import 'tenant_form_screen.dart';

/// Tab "Outlet": profil warung dan daftar menu (laporan Bab 2.2.8.1).
class OutletScreen extends StatelessWidget {
  const OutletScreen({super.key});

  /// Buka halaman Tambah/Edit Menu (push), lalu tampilkan pesan hasilnya
  /// saat halaman ditutup (pop).
  Future<void> _openMenuForm(BuildContext context, {SellerMenu? menu}) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        // Halaman baru berada di luar SellerHomeScreen, jadi provider yang
        // sama diteruskan dengan ChangeNotifierProvider.value.
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<SellerProvider>(),
          child: MenuFormScreen(menu: menu),
        ),
      ),
    );
    if (result != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result)));
    }
  }

  /// Buka halaman Edit Warung dengan provider yang sama.
  Future<void> _openTenantForm(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<SellerProvider>(),
          child: const TenantFormScreen(),
        ),
      ),
    );
    if (result != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result)));
    }
  }

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SellerProvider>();
    final tenant = provider.tenant;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        titleSpacing: 20,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront_outlined),
            const SizedBox(width: 12),
            Text(
              'eaTS Merchant',
              style: textTheme.titleLarge?.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
      floatingActionButton: tenant == null
          ? null
          : _AddMenuButton(onPressed: () => _openMenuForm(context)),
      body: Builder(
        builder: (context) {
          if (provider.isLoading && tenant == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null && tenant == null) {
            return _MessageView(
              icon: Icons.cloud_off,
              message: provider.error!,
              onRetry: provider.load,
            );
          }
          if (tenant == null) {
            return _MessageView(
              icon: Icons.storefront_outlined,
              message: 'Akun ini belum punya warung.',
              onRetry: provider.load,
            );
          }

          final menus = provider.menus;
          return RefreshIndicator(
            onRefresh: provider.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ShopHeaderCard(
                    tenant: tenant,
                    categories: provider.categories,
                    onEdit: () => _openTenantForm(context),
                    onPhotoTap: () => _openTenantForm(context),
                  ),
                ),
                // Pengingat: tanpa titik warung, pembeli tidak melihat jarak
                // dan estimasi antar di checkout.
                if (!tenant.hasLocation) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: AppColors.warning.withValues(alpha: 0.15),
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(Icons.location_off_outlined, color: AppColors.primary),
                      title: const Text('Lokasi warung belum diatur'),
                      subtitle: const Text('Atur titik di peta agar pembeli melihat jarak dan estimasi antar.'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openTenantForm(context),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Text('Daftar Menu', style: textTheme.titleLarge),
                Text(
                  'Kelola ketersediaan menu outlet Anda',
                  style: textTheme.bodySmall?.copyWith(color: const Color(0xFF454652)),
                ),
                const SizedBox(height: 16),
                if (menus.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      'Belum ada menu.\nTekan "Tambah Menu" untuk menambahkan.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                for (final menu in menus)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: MenuItemCard(
                      menu: menu,
                      onToggle: (v) => _run(context, () => provider.setMenuAvailable(menu, v)),
                      onEdit: () => _openMenuForm(context, menu: menu),
                      onIncrement: () => _run(context, () => provider.changeStock(menu, 1)),
                      onDecrement: () => _run(context, () => provider.changeStock(menu, -1)),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Tombol "Tambah Menu" (pill) + tombol bulat "+", sesuai desain.
class _AddMenuButton extends StatelessWidget {
  const _AddMenuButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: const Color(0xE61B207A),
          shape: const StadiumBorder(),
          elevation: 4,
          shadowColor: const Color(0x401B207A),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Tambah Menu',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        FloatingActionButton(
          heroTag: 'seller-add-menu',
          tooltip: 'Tambah menu',
          onPressed: onPressed,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          child: const Icon(Icons.add, size: 28),
        ),
      ],
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({required this.icon, required this.message, required this.onRetry});

  final IconData icon;
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
