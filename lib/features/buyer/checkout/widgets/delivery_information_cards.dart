import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../models/place_result.dart';
import '../models/route_info.dart';
import '../../../../core/theme/app_colors.dart';

class DeliveryInformationCard extends StatelessWidget {
  final PlaceResult? place;
  final bool isLoading;

  const DeliveryInformationCard({
    super.key,
    required this.place,
    required this.isLoading,
  });

  static const navy = AppColors.primary;
  static const secondaryText = AppColors.textSecondary;
  static const borderColor = AppColors.border;

  @override
  Widget build(BuildContext context) {
    return _card(
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.location_on, color: navy, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLoading
                      ? 'Mencari informasi tempat...'
                      : place?.name ?? 'Belum ada titik yang dipilih',
                  style: const TextStyle(
                    color: navy,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if ((place?.address ?? '').isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    place!.address,
                    style: const TextStyle(
                      color: secondaryText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

class RouteInformationCard extends StatelessWidget {
  final RouteInfo? route;
  final bool isLoading;
  final String? error;

  /// True kalau rute dihitung dari titik warung.
  final bool fromStore;

  const RouteInformationCard({
    super.key,
    required this.route,
    required this.isLoading,
    required this.error,
    this.fromStore = false,
  });

  static const navy = AppColors.primary;
  static const secondaryText = AppColors.textSecondary;
  static const borderColor = AppColors.border;

  String _distance() {
    final meters = route?.distanceInMeters;
    if (meters == null) return '-';
    if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(2)} km';
    return '${meters.round()} m';
  }

  String _duration() {
    final seconds = route?.durationInSeconds;
    if (seconds == null) return '-';
    final minutes = (seconds / 60).ceil();
    return minutes == 0 ? 'Kurang dari 1 menit' : '$minutes menit';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _value(
                  Icons.route,
                  fromStore ? 'Jarak dari warung' : 'Jarak rute',
                  isLoading ? 'Menghitung...' : _distance(),
                ),
              ),
              Container(width: 1, height: 38, color: borderColor),
              Expanded(
                child: _value(
                  Icons.access_time,
                  fromStore ? 'Waktu antar' : 'Estimasi waktu',
                  isLoading ? 'Menghitung...' : _duration(),
                ),
              ),
            ],
          ),
          if (error != null || !fromStore) ...[
            const SizedBox(height: 9),
            Text(
              error ??
                  'Lokasi warung belum diatur penjual, jadi jarak dihitung '
                      'dari lokasimu saat ini.',
              style: const TextStyle(
                color: AppColors.warning,
                fontSize: 10,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _value(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Row(
        children: [
          Icon(icon, color: navy, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: secondaryText,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CoordinateCard extends StatelessWidget {
  final LatLng? position;

  const CoordinateCard({super.key, required this.position});

  static const navy = AppColors.primary;
  static const secondaryText = AppColors.textSecondary;
  static const borderColor = AppColors.border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: position == null
          ? const Text(
              'Belum ada titik yang dipilih.',
              style: TextStyle(color: secondaryText, fontSize: 11),
            )
          : Column(
              children: [
                _row('Latitude', position!.latitude),
                const SizedBox(height: 8),
                _row('Longitude', position!.longitude),
              ],
            ),
    );
  }

  Widget _row(String label, double value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: secondaryText, fontSize: 11),
        ),
        Text(
          value.toStringAsFixed(6),
          style: const TextStyle(
            color: navy,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class DeliveryNoteField extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const DeliveryNoteField({
    super.key,
    required this.onChanged,
  });

  static const navy = AppColors.primary;
  static const secondaryText = AppColors.textSecondary;
  static const borderColor = AppColors.border;

  @override
  Widget build(BuildContext context) {
    return TextField(
      maxLines: 2,
      onChanged: onChanged,
      style: const TextStyle(color: navy, fontSize: 11),
      decoration: InputDecoration(
        hintText: 'Contoh: Lantai 2, Ruang Lab A1, depan lift...',
        hintStyle: const TextStyle(
          color: secondaryText,
          fontSize: 10,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: navy),
        ),
      ),
    );
  }
}