import 'package:latlong2/latlong.dart';

class RouteInfo {
  final double distanceInMeters;
  final double durationInSeconds;
  final List<LatLng> points;

  const RouteInfo({
    required this.distanceInMeters,
    required this.durationInSeconds,
    required this.points,
  });
}