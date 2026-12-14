import 'package:eats_b6/core/utils/order_status.dart';
import 'package:eats_b6/services/order_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Status pesanan', () {
    test('Tahap stepper mengikuti nilai status di database', () {
      expect(orderStepOf('pending'), 0);
      expect(orderStepOf('confirmed'), 1);
      expect(orderStepOf('preparing'), 1);
      expect(orderStepOf('on_delivery'), 2);
      expect(orderStepOf('delivered'), 3);
    });

    test('Label status dalam Bahasa Indonesia', () {
      expect(orderStatusLabel('pending'), 'Menunggu Konfirmasi');
      expect(orderStatusLabel('on_delivery'), 'Diantar Kurir');
      expect(orderStatusLabel('cancelled'), 'Dibatalkan');
      expect(isOrderActive('preparing'), isTrue);
      expect(isOrderActive('delivered'), isFalse);
    });

    test('Kode pesanan sama untuk semua peran', () {
      expect(orderCodeOf('3f9a1c22-0000-0000-0000-000000000000'), 'ORD-3F9A1C');
    });
  });

  group('BuyerOrder', () {
    test('Membaca pesanan pembeli lengkap dengan item dan kurir', () {
      final order = BuyerOrder.fromMap({
        'id': 'abcdef12-3456',
        'tenant_id': 't1',
        'status': 'preparing',
        'created_at': '2026-12-10T05:00:00Z',
        'delivery_address': 'Gedung Informatika',
        'subtotal': 21000,
        'delivery_fee': 0,
        'total_amount': 21000,
        'courier_id': 'k1',
        'tenants': {'name': 'Warung Bu Kris', 'address': 'Kantin ITS'},
        'courier': {'full_name': 'Rizky', 'vehicle_plate': 'L 1234 AB'},
        'order_items': [
          {'menu_id': 'm1', 'menu_name': 'Nasi Ayam', 'unit_price': 15000, 'quantity': 1, 'line_total': 15000},
          {'menu_id': 'm2', 'menu_name': 'Es Teh', 'unit_price': 3000, 'quantity': 2, 'line_total': 6000},
        ],
      });

      expect(order.code, 'ORD-ABCDEF');
      expect(order.tenantName, 'Warung Bu Kris');
      expect(order.itemCount, 3);
      expect(order.itemsText, '1× Nasi Ayam, 2× Es Teh');
      expect(order.courierName, 'Rizky');
      expect(order.totalAmount, 21000);
    });
  });
}
