import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:eats_b6/core/theme/app_theme.dart';
import 'package:eats_b6/features/seller/data/seller_repository.dart';
import 'package:eats_b6/features/seller/models/seller_menu.dart';
import 'package:eats_b6/features/seller/models/seller_order.dart';
import 'package:eats_b6/features/seller/providers/seller_provider.dart';
import 'package:eats_b6/features/seller/screens/seller_home_screen.dart';
import 'package:eats_b6/features/seller/utils/formatters.dart';

SellerProvider buatProvider() =>
    SellerProvider(DummySellerRepository(delay: Duration.zero));

void main() {
  group('Formatter', () {
    test('formatRupiah memberi titik pemisah ribuan', () {
      expect(formatRupiah(3000), 'Rp 3.000');
      expect(formatRupiah(42000), 'Rp 42.000');
      expect(formatRupiah(1250000), 'Rp 1.250.000');
    });

    test('formatJam menampilkan jam dua digit', () {
      expect(formatJam(DateTime(2026, 1, 1, 8, 5)), '08:05');
    });
  });

  group('Model', () {
    test('SellerMenu.fromMap membaca baris tabel menus', () {
      final menu = SellerMenu.fromMap({
        'id': 'm1',
        'tenant_id': 't1',
        'name': 'Es Teh Manis',
        'description': null,
        'category': 'Minuman',
        'price': 3000.0,
        'stock': 50,
        'image_url': null,
        'is_available': true,
      });
      expect(menu.price, 3000);
      expect(menu.description, '');
      expect(menu.preparationTime, 10);
      expect(menu.toMap()['tenant_id'], 't1');
      expect(menu.toMap()['preparation_time'], 10);
    });

    test('SellerMenu membaca preparation_time', () {
      final menu = SellerMenu.fromMap({
        'id': 'm2',
        'tenant_id': 't1',
        'name': 'Nasi Ayam Geprek',
        'price': 18000,
        'preparation_time': 15,
      });
      expect(menu.preparationTime, 15);
    });

    test('Teks status sama dengan aturan orders_status_check di database', () {
      const diizinkan = {'pending', 'confirmed', 'preparing', 'on_delivery', 'delivered', 'cancelled'};
      for (final status in OrderStatus.values) {
        expect(diizinkan.contains(status.dbValue), isTrue, reason: status.dbValue);
      }
    });

    test('OrderStatus.fromDb mengenali teks status', () {
      expect(OrderStatus.fromDb('preparing'), OrderStatus.diproses);
      expect(OrderStatus.fromDb('on_delivery'), OrderStatus.diantar);
      expect(OrderStatus.fromDb('Diproses Penjual'), OrderStatus.diproses);
      expect(OrderStatus.fromDb('pesanan masuk'), OrderStatus.masuk);
      expect(OrderStatus.fromDb('pending'), OrderStatus.masuk);
      expect(OrderStatus.fromDb('cancelled'), OrderStatus.dibatalkan);
      expect(OrderStatus.fromDb('tidak dikenal'), OrderStatus.masuk);
    });

    test('SellerOrder.fromMap membaca nama pembeli dari profiles', () {
      final order = SellerOrder.fromMap({
        'id': 'abcdef123',
        'buyer_id': 'b1',
        'tenant_id': 't1',
        'status': 'Pesanan Masuk',
        'total_amount': 42000,
        'created_at': '2026-12-06T01:32:00Z',
        'profiles': {'full_name': 'Andi Pratama'},
        'order_items': [
          {'id': 'i1', 'menu_id': 'm1', 'menu_name': 'Es Teh', 'unit_price': 3000, 'quantity': 2},
        ],
      });
      expect(order.buyerName, 'Andi Pratama');
      expect(order.displayCode, '#ORD-ABCDEF');
      expect(order.items.single.lineTotal, 6000);
    });
  });

  group('SellerProvider', () {
    test('memuat warung, menu, dan pesanan', () async {
      final provider = buatProvider();
      await provider.load();
      expect(provider.tenant?.name, 'Warung Bu Kris');
      expect(provider.menus, isNotEmpty);
      expect(provider.countFor(SellerOrderTab.masuk), 3);
    });

    test('stok tidak bisa kurang dari 0', () async {
      final provider = buatProvider();
      await provider.load();
      final menu = provider.menus.first.copyWith(stock: 0);
      await provider.saveMenu(menu);
      await provider.changeStock(provider.menuById(menu.id)!, -1);
      expect(provider.menuById(menu.id)!.stock, 0);
    });

    test('terima pesanan memindahkan ke tab Diproses', () async {
      final provider = buatProvider();
      await provider.load();
      final order = provider.ordersFor(SellerOrderTab.masuk).first;
      await provider.acceptOrder(order);
      expect(provider.countFor(SellerOrderTab.masuk), 2);
      expect(provider.ordersFor(SellerOrderTab.diproses).any((o) => o.id == order.id), isTrue);
    });

    test('tolak pesanan tanpa mengembalikan stok jika dimatikan', () async {
      final provider = SellerProvider(
        DummySellerRepository(delay: Duration.zero),
        restoreStockOnReject: false,
      );
      await provider.load();
      final order = provider.ordersFor(SellerOrderTab.masuk).first;
      final item = order.items.firstWhere((i) => i.menuId != null);
      final stokAwal = provider.menuById(item.menuId!)!.stock;

      await provider.rejectOrder(order);

      expect(provider.menuById(item.menuId!)!.stock, stokAwal);
    });

    test('tolak pesanan mengembalikan stok menu', () async {
      final provider = buatProvider();
      await provider.load();
      final order = provider.ordersFor(SellerOrderTab.masuk).first;
      final item = order.items.firstWhere((i) => i.menuId != null);
      final stokAwal = provider.menuById(item.menuId!)!.stock;

      await provider.rejectOrder(order);

      expect(provider.menuById(item.menuId!)!.stock, stokAwal + item.quantity);
      expect(provider.ordersFor(SellerOrderTab.batal).any((o) => o.id == order.id), isTrue);
    });

    test('tambah dan hapus menu', () async {
      final provider = buatProvider();
      await provider.load();
      final jumlahAwal = provider.menus.length;

      await provider.addMenu(
        const SellerMenu(id: '', tenantId: '', name: 'Tahu Crispy', price: 5000, stock: 10),
      );
      expect(provider.menus.length, jumlahAwal + 1);

      await provider.deleteMenu(provider.menus.last.id);
      expect(provider.menus.length, jumlahAwal);
    });
  });

  testWidgets('Halaman penjual tampil dan bisa pindah ke tab Outlet', (tester) async {
    final provider = buatProvider();
    await tester.runAsync(provider.load);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(theme: AppTheme.lightTheme, home: const SellerHomeScreen(autoRefresh: false)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Status Warung'), findsOneWidget);
    expect(find.text('Andi Pratama'), findsOneWidget);

    await tester.tap(find.text('Outlet'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Menu'), findsOneWidget);
    expect(find.text('Warung Bu Kris'), findsOneWidget);
  });
}
