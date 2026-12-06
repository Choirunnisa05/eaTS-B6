import 'package:flutter_test/flutter_test.dart';

// Sesuaikan nama package dengan pubspec.yaml.
import '../lib/features/courier/models/courier_accept_result.dart';

void main() {
  group('CourierAcceptResult', () {
    test('Success memiliki status dan pesan yang benar', () {
      final result = CourierAcceptResult.success();

      expect(result.status, CourierAcceptStatus.success);
      expect(result.isSuccess, isTrue);
      expect(result.message, 'Pesanan berhasil diterima.');
    });

    test('Already taken menandakan pesanan sudah diambil', () {
      final result = CourierAcceptResult.alreadyTaken();

      expect(result.status, CourierAcceptStatus.alreadyTaken);
      expect(result.isSuccess, isFalse);
      expect(result.message, 'Pesanan sudah diambil kurir lain.');
    });

    test('Not ready menandakan pesanan belum siap', () {
      final result = CourierAcceptResult.notReady();

      expect(result.status, CourierAcceptStatus.notReady);
      expect(result.isSuccess, isFalse);
      expect(result.message, 'Pesanan belum siap diantar.');
    });

    test('Unauthorized menandakan akses kurir ditolak', () {
      final result = CourierAcceptResult.unauthorized();

      expect(result.status, CourierAcceptStatus.unauthorized);
      expect(result.isSuccess, isFalse);
      expect(result.message, 'Akun tidak memiliki akses sebagai kurir.');
    });

    test('Failed menandakan kegagalan umum', () {
      final result = CourierAcceptResult.failed();

      expect(result.status, CourierAcceptStatus.failed);
      expect(result.isSuccess, isFalse);
      expect(result.message, 'Gagal menerima pesanan. Coba lagi.');
    });
  });
}
