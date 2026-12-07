
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/courier/models/courier_order.dart';

void main() {
  group('CourierOrder Model', () {
    test('Membaca pesanan lengkap dari Supabase', () {
      final json = {
        'id': 'order-001',
        'status': 'pending',
        'delivery_address': 'Gedung Informatika ITS',
        'delivery_fee': 5000,
        'total_amount': 35000,
        'tenants': {
          'name': 'Warung Bu Sari',
          'address': 'Kantin Pusat ITS',
        },
        'order_items': [
          {
            'menu_name': 'Nasi Goreng',
            'quantity': 2,
            'unit_price': 15000,
            'line_total': 30000,
          },
        ],
      };

      final order = CourierOrder.fromJson(json);

      expect(order.id, 'order-001');
      expect(order.tenantName, 'Warung Bu Sari');
      expect(order.pickupAddress, 'Kantin Pusat ITS');
      expect(order.deliveryAddress, 'Gedung Informatika ITS');
      expect(order.items.length, 1);
      expect(order.items.first.menuName, 'Nasi Goreng');
      expect(order.items.first.quantity, 2);
      expect(order.totalAmount, 35000);
    });

    test('Tetap berhasil jika order_items kosong', () {
      final json = {
        'id': 'order-002',
        'status': 'pending',
        'delivery_address': 'ITS',
        'delivery_fee': 0,
        'total_amount': 7755,
        'tenants': {
          'name': 'Warung Bu Kris',
          'address': 'Kantin Pusat ITS',
        },
        'order_items': [],
      };

      final order = CourierOrder.fromJson(json);

      expect(order.items, isEmpty);
      expect(order.tenantName, 'Warung Bu Kris');
      expect(order.totalAmount, 7755);
    });
  });
}
