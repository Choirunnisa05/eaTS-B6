import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../cart/providers/cart_provider.dart';
import '../models/delivery_selection.dart';
import '../providers/checkout_provider.dart';
import '../widgets/delivery_map.dart';
import '../widgets/delivery_information_cards.dart';
import '../widgets/location_search_field.dart';
import '../widgets/search_result_list.dart';
import '../../../../core/theme/app_colors.dart';

export '../models/delivery_selection.dart';

class DeliveryPointScreen extends StatefulWidget {
  const DeliveryPointScreen({super.key});

  @override
  State<DeliveryPointScreen> createState() =>
      _DeliveryPointScreenState();
}

class _DeliveryPointScreenState extends State<DeliveryPointScreen> {
  static const Color navy = AppColors.primary;
  static const Color background = AppColors.background;
  static const Color secondaryText = AppColors.textSecondary;

  final MapController _mapController = MapController();
  final TextEditingController _searchController =
      TextEditingController();

  bool _mapReady = false;
  Timer? _mapTapTimer;
  int _mapTapRequest = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _prepare();
    });
  }

  /// Muat titik warung & waktu persiapan dari keranjang, lalu cari lokasi
  /// pembeli. Urutannya penting: rute dihitung dari titik warung.
  Future<void> _prepare() async {
    final checkout = context.read<CheckoutProvider>();
    final items = context.read<CartProvider>().items;
    if (items.isNotEmpty) {
      await checkout.loadStore(
        tenantId: items.first.tenantId,
        menuIds: items.map((item) => item.menuId).toSet().toList(),
      );
    }
    if (!mounted) return;
    await checkout.initializeLocation();
  }

  @override
  void dispose() {
    _mapTapTimer?.cancel();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onMapReady() {
    _mapReady = true;

    final provider = context.read<CheckoutProvider>();
    final position = provider.currentPosition ??
        CheckoutProvider.fallbackPosition;

    _mapController.move(
      position,
      provider.currentPosition == null ? 15 : 17,
    );

    // Jika GPS gagal, tetap siapkan titik fallback untuk dipilih.
    if (provider.selectedPosition == null) {
      provider.selectLocation(
        CheckoutProvider.fallbackPosition,
        calculateRoute: provider.storePosition != null,
      );
    }
  }

  void _moveMap(LatLng position) {
    if (!_mapReady) return;
    _mapController.move(position, 17);
  }

  void _onMapTap(TapPosition tapPosition, LatLng position) {
    _mapTapTimer?.cancel();

    final request = ++_mapTapRequest;

    _mapTapTimer = Timer(
      const Duration(milliseconds: 300),
      () {
        if (!mounted || request != _mapTapRequest) return;

        context.read<CheckoutProvider>().selectLocation(position);
      },
    );
  }

  Future<void> _search() async {
    FocusScope.of(context).unfocus();

    await context.read<CheckoutProvider>().searchPlaces(
          _searchController.text,
        );
  }

  Future<void> _chooseSearchResult(dynamic result) async {
    await context
        .read<CheckoutProvider>()
        .selectSearchResult(result);

    if (!mounted) return;

    final position =
        context.read<CheckoutProvider>().selectedPosition;

    if (position != null) {
      _moveMap(position);
    }
  }

  void _confirmLocation() {
    final provider = context.read<CheckoutProvider>();
    final selection = provider.createDeliverySelection();

    if (selection == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tentukan titik pengantaran dan tunggu informasi lokasi selesai dimuat.',
          ),
        ),
      );
      return;
    }

    Navigator.pop<DeliverySelection>(context, selection);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CheckoutProvider>(
      builder: (context, checkout, child) {
        final initialPosition = checkout.currentPosition ??
            checkout.selectedPosition ??
            CheckoutProvider.fallbackPosition;

        return Scaffold(
          backgroundColor: background,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back, color: navy),
            ),
            title: const Text(
              'Pilih Titik Antar',
              style: TextStyle(
                color: navy,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              DeliveryMap(
                controller: _mapController,
                initialPosition: initialPosition,
                currentPosition: checkout.currentPosition,
                selectedPosition: checkout.selectedPosition,
                storePosition: checkout.storePosition,
                routeInfo: checkout.routeInfo,
                isLoadingLocation: checkout.isLoadingLocation,
                onMapReady: _onMapReady,
                onTap: _onMapTap,
                onCurrentLocation: () async {
                  await checkout.initializeLocation();
                  if (!mounted) return;

                  final position = checkout.currentPosition;
                  if (position != null) _moveMap(position);
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(17, 18, 17, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (checkout.locationError != null) ...[
                      _errorMessage(checkout.locationError!),
                      const SizedBox(height: 12),
                    ],
                    const Text(
                      'Cari Departemen / Gedung',
                      style: TextStyle(
                        color: navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    LocationSearchField(
                      controller: _searchController,
                      isSearching: checkout.isSearching,
                      error: checkout.searchError,
                      onSearch: _search,
                    ),
                    if (checkout.isSearching) ...[
                      const SizedBox(height: 12),
                      const Center(
                        child: CircularProgressIndicator(
                          color: navy,
                          strokeWidth: 2,
                        ),
                      ),
                    ],
                    if (checkout.searchResults.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SearchResultList(
                        results: checkout.searchResults,
                        onSelected: _chooseSearchResult,
                      ),
                    ],
                    const SizedBox(height: 20),
                    _sectionTitle('TITIK PENGANTARAN TERPILIH'),
                    const SizedBox(height: 9),
                    DeliveryInformationCard(
                      place: checkout.selectedPlace,
                      isLoading: checkout.isLoadingPlace,
                    ),
                    const SizedBox(height: 16),
                    _sectionTitle('JARAK DAN ESTIMASI WAKTU'),
                    const SizedBox(height: 9),
                    RouteInformationCard(
                      route: checkout.routeInfo,
                      isLoading: checkout.isLoadingRoute,
                      error: checkout.routeError,
                      fromStore: checkout.storePosition != null,
                    ),
                    const SizedBox(height: 16),
                    _sectionTitle('KOORDINAT TITIK ANTAR'),
                    const SizedBox(height: 9),
                    CoordinateCard(
                      position: checkout.selectedPosition,
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Keterangan Tambahan',
                      style: TextStyle(
                        color: navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DeliveryNoteField(
                      onChanged: checkout.updateAdditionalNote,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Bantu kurir menemukanmu dengan detail lantai atau patokan terdekat.',
                      style: TextStyle(
                        color: secondaryText,
                        fontSize: 10,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
              child: SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: checkout.selectedPosition == null ||
                          checkout.isLoadingPlace
                      ? null
                      : _confirmLocation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade400,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text(
                    'Konfirmasi Titik Antar',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: secondaryText,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _errorMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.deepOrange,
          fontSize: 11,
        ),
      ),
    );
  }
}