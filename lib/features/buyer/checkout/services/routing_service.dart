import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../models/route_info.dart';

class RoutingService {
  Future<RouteInfo> getRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final coordinates =
        '${origin.longitude},${origin.latitude};'
        '${destination.longitude},${destination.latitude}';

    final uri = Uri.https(
      'router.project-osrm.org',
      '/route/v1/driving/$coordinates',
      {
        'overview': 'full',
        'geometries': 'geojson',
      },
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Gagal menghitung rute.');
    }

    final data = Map<String, dynamic>.from(
      jsonDecode(response.body),
    );

    final routes = data['routes'] as List<dynamic>?;

    if (data['code'] != 'Ok' ||
        routes == null ||
        routes.isEmpty) {
      throw Exception(
        'Rute kendaraan menuju titik ini tidak ditemukan.',
      );
    }

    final route = Map<String, dynamic>.from(routes.first);
    final geometry = Map<String, dynamic>.from(route['geometry']);

    final coordinatesList =
        geometry['coordinates'] as List<dynamic>;

    final points = coordinatesList.map((coordinate) {
      final point = coordinate as List<dynamic>;

      return LatLng(
        (point[1] as num).toDouble(),
        (point[0] as num).toDouble(),
      );
    }).toList();

    return RouteInfo(
      distanceInMeters: (route['distance'] as num).toDouble(),
      durationInSeconds: (route['duration'] as num).toDouble(),
      points: points,
    );
  }
}