import 'package:geolocator/geolocator.dart';

/// Mengambil koordinat HP saat ini (dipakai untuk mengatur titik warung).
/// Melempar Exception berisi pesan yang bisa langsung ditampilkan.
Future<({double latitude, double longitude})> getCurrentCoordinates() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw Exception('Layanan lokasi (GPS) belum aktif.');
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw Exception('Izin lokasi belum diberikan.');
  }
  if (permission == LocationPermission.deniedForever) {
    throw Exception('Izin lokasi ditolak permanen. Aktifkan di pengaturan.');
  }

  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );
  return (latitude: position.latitude, longitude: position.longitude);
}
