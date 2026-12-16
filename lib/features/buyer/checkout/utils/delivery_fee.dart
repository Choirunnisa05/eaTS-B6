/// Tarif ongkos kirim eaTS (area kampus).
///
/// - 1 km pertama: Rp3.000
/// - setiap km berikutnya (dibulatkan ke atas): +Rp1.000
/// - maksimal Rp10.000
///
/// Kalau jarak belum bisa dihitung (lokasi warung belum diatur),
/// dipakai tarif minimum supaya kurir tetap mendapat ongkos.
class DeliveryFee {
  DeliveryFee._();

  static const int baseFee = 3000;
  static const int perKm = 1000;
  static const int maxFee = 10000;

  static int forDistance(double? meters) {
    if (meters == null || meters <= 1000) return baseFee;
    final extraKm = ((meters - 1000) / 1000).ceil();
    final fee = baseFee + extraKm * perKm;
    return fee > maxFee ? maxFee : fee;
  }
}
