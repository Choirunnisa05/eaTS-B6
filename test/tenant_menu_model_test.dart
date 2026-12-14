import 'package:eats_b6/features/tenant_menu/models/menu_item.dart';
import 'package:eats_b6/features/tenant_menu/models/tenant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Warung tanpa alamat dan status tetap bisa dibaca', () {
    final tenant = Tenant.fromJson({
      'id': 'f1325a15',
      'name': 'Mie Ayam Pak Kumis',
      'address': null,
      'is_open': null,
    });

    expect(tenant.address, isNull);
    expect(tenant.isOpen, isFalse);
  });

  test('Menu dengan stok kosong tidak bisa dipesan', () {
    final menu = MenuItem.fromJson({
      'id': 'm1',
      'tenant_id': 't1',
      'name': 'Es Teh',
      'price': 3000,
      'stock': 0,
      'is_available': true,
    });

    expect(menu.canOrder, isFalse);
    expect(menu.price, 3000);
  });

  test('Menu lama dengan kolom kosong dianggap tidak tersedia', () {
    final menu = MenuItem.fromJson({
      'id': 'm2',
      'tenant_id': 't1',
      'name': 'Nasi Ayam',
      'price': 15000,
      'stock': null,
      'is_available': null,
    });

    expect(menu.stock, 0);
    expect(menu.canOrder, isFalse);
  });
}
