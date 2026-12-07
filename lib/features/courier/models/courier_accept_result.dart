enum CourierAcceptStatus {
  success,
  alreadyTaken,
  notReady,
  unauthorized,
  failed,
}

class CourierAcceptResult {
  final CourierAcceptStatus status;
  final String message;

  const CourierAcceptResult({required this.status, required this.message});

  bool get isSuccess => status == CourierAcceptStatus.success;

  factory CourierAcceptResult.success() {
    return const CourierAcceptResult(
      status: CourierAcceptStatus.success,
      message: 'Pesanan berhasil diterima.',
    );
  }

  factory CourierAcceptResult.alreadyTaken() {
    return const CourierAcceptResult(
      status: CourierAcceptStatus.alreadyTaken,
      message: 'Pesanan sudah diambil kurir lain.',
    );
  }

  factory CourierAcceptResult.notReady() {
    return const CourierAcceptResult(
      status: CourierAcceptStatus.notReady,
      message: 'Pesanan belum siap diantar.',
    );
  }

  factory CourierAcceptResult.unauthorized() {
    return const CourierAcceptResult(
      status: CourierAcceptStatus.unauthorized,
      message: 'Akun tidak memiliki akses sebagai kurir.',
    );
  }

  factory CourierAcceptResult.failed() {
    return const CourierAcceptResult(
      status: CourierAcceptStatus.failed,
      message: 'Gagal menerima pesanan. Coba lagi.',
    );
  }
}
