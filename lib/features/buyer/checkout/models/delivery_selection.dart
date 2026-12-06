class DeliverySelection {
  final String locationName;
  final String locationAddress;
  final String additionalNote;
  final double latitude;
  final double longitude;
  final double? distanceInMeters;
  final double? durationInSeconds;

  const DeliverySelection({
    required this.locationName,
    required this.locationAddress,
    required this.additionalNote,
    required this.latitude,
    required this.longitude,
    this.distanceInMeters,
    this.durationInSeconds,
  });
}