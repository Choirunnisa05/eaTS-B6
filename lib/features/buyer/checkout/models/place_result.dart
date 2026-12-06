import 'package:latlong2/latlong.dart';

class PlaceResult {
  final String name;
  final String address;
  final LatLng position;

  const PlaceResult({
    required this.name,
    required this.address,
    required this.position,
  });
}