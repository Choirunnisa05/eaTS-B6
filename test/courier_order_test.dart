
import 'package:flutter_test/flutter_test.dart';

import 'package:eats_b6/features/courier/models/courier_order.dart';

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

    test('Membaca nama pembeli, kode pesanan, dan status pengantaran', () {
      final order = CourierOrder.fromJson({
        'id': 'abcdef12-3456-7890-abcd-ef1234567890',
        'status': 'on_delivery',
        'courier_id': 'kurir-1',
        'delivery_address': 'Asrama ITS',
        'delivery_fee': 3000,
        'total_amount': 18000,
        'created_at': '2026-12-10T05:00:00Z',
        'buyer': {'full_name': 'Budi', 'phone': '0812'},
        'tenants': {'name': 'Warung Bu Kris', 'address': 'Kantin ITS'},
        'order_items': [],
      });

      expect(order.code, 'ORD-ABCDEF');
      expect(order.buyerName, 'Budi');
      expect(order.isPickedUp, isTrue);
      expect(order.isOngoing, isTrue);
      expect(order.createdAt, isNotNull);
    });

    test('Pesanan selesai tidak dianggap berjalan', () {
      final order = CourierOrder.fromJson({
        'id': 'order-003',
        'status': 'delivered',
        'tenants': null,
        'order_items': [],
      });

      expect(order.isOngoing, isFalse);
      expect(order.buyerName, 'Pembeli');
      expect(order.tenantName, 'Restoran');
    });

    test('Menghitung jarak warung ke titik antar', () {
      final order = CourierOrder.fromJson({
        'id': 'order-004',
        'status': 'preparing',
        'delivery_latitude': -7.2795,
        'delivery_longitude': 112.7975,
        'tenants': {'name': 'Warung Bu Kris', 'latitude': -7.2820, 'longitude': 112.7950},
        'order_items': [],
      });

      expect(order.distanceInMeters, isNotNull);
      expect(order.distanceInMeters!, greaterThan(300));
      expect(order.distanceText, contains('menit'));
    });

    test('Tanpa koordinat warung, jarak tidak ditampilkan', () {
      final order = CourierOrder.fromJson({
        'id': 'order-005',
        'status': 'preparing',
        'tenants': {'name': 'Mie Ayam Pak Kumis'},
        'order_items': [],
      });

      expect(order.distanceText, isNull);
    });
  });
}
