import 'package:eats_b6/features/buyer/checkout/utils/delivery_fee.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Tarif ongkir sesuai jarak', () {
    expect(DeliveryFee.forDistance(null), 3000);
    expect(DeliveryFee.forDistance(800), 3000);
    expect(DeliveryFee.forDistance(1000), 3000);
    expect(DeliveryFee.forDistance(1200), 4000);
    expect(DeliveryFee.forDistance(2500), 5000);
    expect(DeliveryFee.forDistance(50000), 10000);
  });
}
