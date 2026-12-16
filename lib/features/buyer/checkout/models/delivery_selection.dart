import '../utils/delivery_fee.dart';

class DeliverySelection {
  final String locationName;
  final String locationAddress;
  final String additionalNote;
  final double latitude;
  final double longitude;
  final double? distanceInMeters;
  final double? durationInSeconds;

  /// Waktu persiapan terlama dari menu yang dipesan (menit).
  final int preparationMinutes;

  /// True kalau jarak dihitung dari titik warung (bukan lokasi perangkat).
  final bool fromStore;

  const DeliverySelection({
    required this.locationName,
    required this.locationAddress,
    required this.additionalNote,
    required this.latitude,
    required this.longitude,
    this.distanceInMeters,
    this.durationInSeconds,
    this.preparationMinutes = 0,
    this.fromStore = false,
  });

  /// Ongkos kirim sesuai jarak warung -> titik antar (lihat DeliveryFee).
  int get deliveryFee => DeliveryFee.forDistance(distanceInMeters);
}