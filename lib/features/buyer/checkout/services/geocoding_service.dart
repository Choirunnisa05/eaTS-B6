import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../models/place_result.dart';

class GeocodingService {
  static DateTime? _lastRequest;

  Future<http.Response> _request(
    String endpoint,
    Map<String, String> parameters,
  ) async {
    final now = DateTime.now();
    final lastRequest = _lastRequest;

    if (lastRequest != null) {
      final elapsed = now.difference(lastRequest);
      const minimumInterval = Duration(milliseconds: 1100);

      if (elapsed < minimumInterval) {
        await Future.delayed(minimumInterval - elapsed);
      }
    }

    _lastRequest = DateTime.now();

    final uri = Uri.https(
      'nominatim.openstreetmap.org',
      endpoint,
      parameters,
    );

    return http.get(
      uri,
      headers: const {
        'Accept-Language': 'id',
        'User-Agent': 'eaTS-B6 Flutter Application',
      },
    );
  }

  Future<List<PlaceResult>> searchPlaces(String query) async {
    final response = await _request(
      '/search',
      {
        'q': '$query, Indonesia',
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': '6',
        'countrycodes': 'id',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Pencarian tempat gagal. Coba lagi.');
    }

    final data = jsonDecode(response.body) as List<dynamic>;

    return data.map((item) {
      final result = Map<String, dynamic>.from(item);

      final displayName =
          result['display_name']?.toString() ?? '';
      final name = result['name']?.toString();

      return PlaceResult(
        name: name != null && name.isNotEmpty
            ? name
            : displayName.split(',').first,
        address: displayName,
        position: LatLng(
          double.parse(result['lat'].toString()),
          double.parse(result['lon'].toString()),
        ),
      );
    }).toList();
  }

  Future<PlaceResult> reverseGeocode(LatLng position) async {
    final response = await _request(
      '/reverse',
      {
        'lat': position.latitude.toString(),
        'lon': position.longitude.toString(),
        'format': 'jsonv2',
        'addressdetails': '1',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Informasi tempat tidak tersedia.');
    }

    final data = Map<String, dynamic>.from(
      jsonDecode(response.body),
    );

    final address = data['address'] is Map
        ? Map<String, dynamic>.from(data['address'])
        : <String, dynamic>{};

    final displayName =
        data['display_name']?.toString() ?? '';

    final possibleNames = [
      data['name'],
      address['amenity'],
      address['building'],
      address['leisure'],
      address['university'],
      address['college'],
      address['road'],
    ];

    var placeName = 'Titik pengantaran terpilih';

    for (final value in possibleNames) {
      if (value != null && value.toString().trim().isNotEmpty) {
        placeName = value.toString();
        break;
      }
    }

    return PlaceResult(
      name: placeName,
      address: displayName,
      position: position,
    );
  }
}