import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  /// Titik warung (tenants.latitude/longitude). Rute dihitung dari sini
  /// ke titik antar, karena kurir berangkat dari warung.
  LatLng? storePosition;
  String? storeName;

  /// Waktu persiapan terlama dari menu di keranjang (menus.preparation_time).
  int preparationMinutes = 0;

  String? _storeTenantId;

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

  /// Muat titik warung dan waktu persiapan menu sebelum menghitung rute.
  /// Dipanggil DeliveryPointScreen dengan tenant dan menu dari keranjang.
  Future<void> loadStore({
    required String tenantId,
    required List<String> menuIds,
  }) async {
    final db = Supabase.instance.client;
    try {
      final tenant = await db
          .from('tenants')
          .select('name, latitude, longitude')
          .eq('id', tenantId)
          .maybeSingle();
      final lat = (tenant?['latitude'] as num?)?.toDouble();
      final lng = (tenant?['longitude'] as num?)?.toDouble();
      storePosition = (lat != null && lng != null) ? LatLng(lat, lng) : null;
      storeName = tenant?['name'] as String?;
    } catch (_) {
      storePosition = null;
    }

    try {
      if (menuIds.isEmpty) {
        preparationMinutes = 0;
      } else {
        final menus = await db
            .from('menus')
            .select('preparation_time')
            .inFilter('id', menuIds);
        preparationMinutes = menus
            .map((m) => (m['preparation_time'] as num?)?.toInt() ?? 0)
            .fold(0, (max, v) => v > max ? v : max);
      }
    } catch (_) {
      preparationMinutes = 0;
    }

    final changedStore = _storeTenantId != tenantId;
    _storeTenantId = tenantId;
    notifyListeners();

    // Pindah warung (atau titik sudah dipilih sebelumnya): hitung ulang rute.
    final selected = selectedPosition;
    if (selected != null && (changedStore || routeInfo == null)) {
      await calculateRouteFor(selected, _selectionRequestId);
    }
  }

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

      // Kalau titik warung diketahui, langsung hitung rute warung -> pembeli.
      await selectLocation(
        position,
        calculateRoute: storePosition != null,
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
    // Kurir berangkat dari warung. Kalau penjual belum mengatur titik
    // warung, jarak dihitung dari lokasi perangkat seperti sebelumnya.
    final origin = storePosition ?? currentPosition;

    if (origin == null) {
      routeError =
          'Lokasi warung belum diatur penjual, jadi jarak dan waktu belum bisa dihitung.';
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
      preparationMinutes: preparationMinutes,
      fromStore: storePosition != null,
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
    storePosition = null;
    storeName = null;
    preparationMinutes = 0;
    _storeTenantId = null;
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