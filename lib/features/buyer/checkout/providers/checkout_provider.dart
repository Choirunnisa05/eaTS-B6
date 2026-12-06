import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../models/delivery_selection.dart';
import '../models/place_result.dart';
import '../models/route_info.dart';
import '../services/geocoding_service.dart';
import '../services/location_service.dart';
import '../services/routing_service.dart';

class CheckoutProvider extends ChangeNotifier {
  final LocationService _locationService = LocationService();
  final GeocodingService _geocodingService = GeocodingService();
  final RoutingService _routingService = RoutingService();

  static const LatLng fallbackPosition = LatLng(
    -7.2575,
    112.7521,
  );

  LatLng? currentPosition;
  LatLng? selectedPosition;

  PlaceResult? selectedPlace;
  RouteInfo? routeInfo;

  List<PlaceResult> searchResults = [];

  String additionalNote = '';

  bool isLoadingLocation = false;
  bool isSearching = false;
  bool isLoadingPlace = false;
  bool isLoadingRoute = false;

  String? locationError;
  String? searchError;
  String? routeError;

  int _selectionRequestId = 0;

  Future<void> initializeLocation() async {
    if (isLoadingLocation) return;

    isLoadingLocation = true;
    locationError = null;
    notifyListeners();

    try {
      final position =
          await _locationService.getCurrentLocation();

      currentPosition = position;
      selectedPosition = position;

      await selectLocation(
        position,
        calculateRoute: false,
      );
    } catch (error) {
      locationError = _cleanError(error);
      selectedPosition ??= fallbackPosition;
    } finally {
      isLoadingLocation = false;
      notifyListeners();
    }
  }

  Future<void> searchPlaces(String query) async {
    if (query.trim().isEmpty) {
      searchError = 'Masukkan nama tempat yang ingin dicari.';
      searchResults = [];
      notifyListeners();
      return;
    }

    isSearching = true;
    searchError = null;
    searchResults = [];
    notifyListeners();

    try {
      searchResults =
          await _geocodingService.searchPlaces(query.trim());

      if (searchResults.isEmpty) {
        searchError =
            'Tempat tidak ditemukan. Coba kata kunci lain.';
      }
    } catch (error) {
      searchError = _cleanError(error);
    } finally {
      isSearching = false;
      notifyListeners();
    }
  }

  Future<void> selectSearchResult(PlaceResult result) async {
    searchResults = [];
    searchError = null;

    await selectLocation(result.position);
  }

  Future<void> selectLocation(
    LatLng position, {
    bool calculateRoute = true,
  }) async {
    final requestId = ++_selectionRequestId;

    selectedPosition = position;
    selectedPlace = null;
    routeInfo = null;
    routeError = null;
    isLoadingPlace = true;
    isLoadingRoute = false;
    notifyListeners();

    try {
      selectedPlace =
          await _geocodingService.reverseGeocode(position);
    } catch (_) {
      selectedPlace = PlaceResult(
        name: 'Titik koordinat terpilih',
        address:
            'Nama tempat tidak ditemukan. Koordinat tetap tersimpan.',
        position: position,
      );
    }

    if (requestId != _selectionRequestId) return;

    isLoadingPlace = false;
    notifyListeners();

    if (calculateRoute) {
      await calculateRouteFor(position, requestId);
    }
  }

  Future<void> calculateRouteFor(
    LatLng destination,
    int requestId,
  ) async {
    final origin = currentPosition;

    if (origin == null) {
      routeError =
          'Aktifkan lokasi perangkat untuk menghitung jarak dan waktu.';
      notifyListeners();
      return;
    }

    final straightDistance = Distance().as(
      LengthUnit.Meter,
      origin,
      destination,
    );

    if (straightDistance < 10) {
      routeInfo = RouteInfo(
        distanceInMeters: 0,
        durationInSeconds: 0,
        points: [origin],
      );
      routeError = null;
      notifyListeners();
      return;
    }

    isLoadingRoute = true;
    routeError = null;
    routeInfo = null;
    notifyListeners();

    try {
      final result = await _routingService.getRoute(
        origin: origin,
        destination: destination,
      );

      if (requestId != _selectionRequestId) return;

      routeInfo = result;
    } catch (error) {
      if (requestId != _selectionRequestId) return;

      routeError = _cleanError(error);
    } finally {
      if (requestId == _selectionRequestId) {
        isLoadingRoute = false;
        notifyListeners();
      }
    }
  }

  void updateAdditionalNote(String value) {
    additionalNote = value;
  }

  DeliverySelection? createDeliverySelection() {
    final position = selectedPosition;
    if (position == null || isLoadingPlace) return null;

    return DeliverySelection(
      locationName:
          selectedPlace?.name ?? 'Titik koordinat terpilih',
      locationAddress: selectedPlace?.address ?? '',
      additionalNote: additionalNote.trim(),
      latitude: position.latitude,
      longitude: position.longitude,
      distanceInMeters: routeInfo?.distanceInMeters,
      durationInSeconds: routeInfo?.durationInSeconds,
    );
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void reset() {
    _selectionRequestId++;
    currentPosition = null;
    selectedPosition = null;
    selectedPlace = null;
    routeInfo = null;
    searchResults = [];
    additionalNote = '';
    locationError = null;
    searchError = null;
    routeError = null;
    isLoadingLocation = false;
    isSearching = false;
    isLoadingPlace = false;
    isLoadingRoute = false;
    notifyListeners();
  }
}