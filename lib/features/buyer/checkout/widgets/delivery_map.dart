import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/route_info.dart';
import '../../../../core/theme/app_colors.dart';

class DeliveryMap extends StatelessWidget {
  final MapController controller;
  final LatLng initialPosition;
  final LatLng? currentPosition;
  final LatLng? selectedPosition;

  /// Titik warung, asal rute kurir.
  final LatLng? storePosition;
  final RouteInfo? routeInfo;
  final bool isLoadingLocation;
  final VoidCallback onMapReady;
  final void Function(TapPosition, LatLng) onTap;
  final VoidCallback onCurrentLocation;

  const DeliveryMap({
    super.key,
    required this.controller,
    required this.initialPosition,
    required this.currentPosition,
    required this.selectedPosition,
    this.storePosition,
    required this.routeInfo,
    required this.isLoadingLocation,
    required this.onMapReady,
    required this.onTap,
    required this.onCurrentLocation,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Stack(
        children: [
          FlutterMap(
            mapController: controller,
            options: MapOptions(
              initialCenter: initialPosition,
              initialZoom: currentPosition == null ? 15 : 17,
              minZoom: 3,
              maxZoom: 19,
              onMapReady: onMapReady,
              onTap: onTap,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'eats_b6',
                maxZoom: 19,
              ),
              if (routeInfo != null && routeInfo!.points.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routeInfo!.points,
                      strokeWidth: 4,
                      color: const Color(0xFF4169E1),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (storePosition != null)
                    Marker(
                      point: storePosition!,
                      width: 48,
                      height: 55,
                      child: const Column(
                        children: [
                          Icon(
                            Icons.storefront,
                            color: AppColors.primary,
                            size: 27,
                          ),
                          Text(
                            'Warung',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              backgroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (currentPosition != null)
                    Marker(
                      point: currentPosition!,
                      width: 48,
                      height: 55,
                      child: const Column(
                        children: [
                          Icon(
                            Icons.my_location,
                            color: Colors.blue,
                            size: 27,
                          ),
                          Text(
                            'Kamu',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                              backgroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (selectedPosition != null)
                    Marker(
                      point: selectedPosition!,
                      width: 45,
                      height: 45,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_pin,
                        color: AppColors.error,
                        size: 42,
                      ),
                    ),
                ],
              ),
              RichAttributionWidget(
                alignment: AttributionAlignment.bottomLeft,
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          Positioned(
            right: 12,
            top: 12,
            child: Column(
              children: [
                _control(
                  Icons.add,
                  () => _zoom(controller, 1),
                ),
                const SizedBox(height: 6),
                _control(
                  Icons.remove,
                  () => _zoom(controller, -1),
                ),
                const SizedBox(height: 6),
                _control(
                  Icons.my_location,
                  onCurrentLocation,
                ),
              ],
            ),
          ),
          if (isLoadingLocation)
            Positioned(
              left: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Mencari lokasi...',
                      style: TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _control(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(7),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 19, color: AppColors.primary),
        ),
      ),
    );
  }

  void _zoom(MapController controller, double change) {
    final camera = controller.camera;
    final nextZoom = (camera.zoom + change).clamp(3.0, 19.0);
    controller.move(camera.center, nextZoom);
  }
}