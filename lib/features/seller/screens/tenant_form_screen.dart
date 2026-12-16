import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/seller_provider.dart';
import '../utils/current_location.dart';
import '../utils/photo_picker.dart';
import '../widgets/menu_image.dart';

/// Halaman Edit Warung: nama, deskripsi, alamat, telepon, foto, dan titik
/// lokasi warung di peta (dipakai pembeli untuk menghitung jarak & estimasi).
///
/// Dibuka dari tombol "Edit" (atau foto) di kartu warung pada tab Outlet.
/// Data disimpan ke tabel `tenants` lewat SellerProvider.updateTenant,
/// lalu halaman ditutup dengan Navigator.pop membawa pesan hasil.
class TenantFormScreen extends StatefulWidget {
  const TenantFormScreen({super.key});

  @override
  State<TenantFormScreen> createState() => _TenantFormScreenState();
}

class _TenantFormScreenState extends State<TenantFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;

  String? _imageUrl;
  double? _latitude;
  double? _longitude;
  bool _isSaving = false;
  bool _isUploading = false;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    final tenant = context.read<SellerProvider>().tenant;
    _nameController = TextEditingController(text: tenant?.name ?? '');
    _descriptionController = TextEditingController(text: tenant?.description ?? '');
    _addressController = TextEditingController(text: tenant?.address ?? '');
    _phoneController = TextEditingController(text: tenant?.phone ?? '');
    _imageUrl = tenant?.imageUrl;
    _latitude = tenant?.latitude;
    _longitude = tenant?.longitude;
  }

  /// Isi titik warung dari GPS. Paling akurat kalau dibuka saat berada di warung.
  Future<void> _useCurrentLocation() async {
    if (_isLocating) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLocating = true);
    try {
      final coords = await getCurrentCoordinates();
      if (!mounted) return;
      setState(() {
        _latitude = coords.latitude;
        _longitude = coords.longitude;
      });
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('${e.toString().replaceFirst('Exception: ', '')} '
              'Kamu juga bisa mengetuk peta untuk memilih titik warung.'),
        ));
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    if (_isUploading || _isSaving) return;
    final provider = context.read<SellerProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final photo = await pickPhotoFromGallery();
      if (photo == null || !mounted) return;
      setState(() => _isUploading = true);
      final url = await provider.uploadImage(photo.bytes, photo.fileName);
      if (!mounted) return;
      setState(() => _imageUrl = url);
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Gagal mengganti foto: $e')));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _save() async {
    if (_isSaving || _isUploading || !_formKey.currentState!.validate()) return;
    final provider = context.read<SellerProvider>();
    final tenant = provider.tenant;
    if (tenant == null) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _isSaving = true);
    try {
      await provider.updateTenant(
        tenant.copyWith(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          address: _addressController.text.trim(),
          phone: _phoneController.text.trim(),
          imageUrl: _imageUrl,
          latitude: _latitude,
          longitude: _longitude,
        ),
      );
      navigator.pop('Data warung disimpan');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan warung: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          'Edit Warung',
          style: textTheme.titleLarge?.copyWith(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Simpan'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            SizedBox(
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MenuImage(
                    imageUrl: _imageUrl,
                    borderRadius: 0,
                    placeholderIcon: Icons.storefront_outlined,
                  ),
                  if (_isUploading)
                    const ColoredBox(
                      color: Color(0x66000000),
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: FilledButton.tonalIcon(
                      onPressed: _isUploading ? null : _changePhoto,
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text('Ganti Foto'),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _field(
                    label: 'Nama Warung',
                    controller: _nameController,
                    hint: 'Contoh: Warung Bu Kris',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama warung wajib diisi'
                        : null,
                  ),
                  _field(
                    label: 'Deskripsi',
                    controller: _descriptionController,
                    hint: 'Ceritakan singkat tentang warungmu',
                    maxLines: 3,
                  ),
                  _field(
                    label: 'Alamat / Lokasi Kantin',
                    controller: _addressController,
                    hint: 'Contoh: Kantin Kampus ITS Sukolilo',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Alamat wajib diisi agar kurir bisa menjemput'
                        : null,
                  ),
                  _field(
                    label: 'Nomor Telepon',
                    controller: _phoneController,
                    hint: '08xxxxxxxxxx',
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                  _LocationSection(
                    latitude: _latitude,
                    longitude: _longitude,
                    isLocating: _isLocating,
                    onUseCurrentLocation: _useCurrentLocation,
                    onPick: (point) => setState(() {
                      _latitude = point.latitude;
                      _longitude = point.longitude;
                    }),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Simpan Perubahan'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.titleSmall?.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            textCapitalization: maxLines > 1
                ? TextCapitalization.sentences
                : TextCapitalization.words,
            decoration: InputDecoration(hintText: hint),
            validator: validator,
          ),
        ],
      ),
    );
  }
}

/// Bagian "Lokasi Warung": peta kecil + tombol pakai lokasi sekarang.
/// Ketuk peta untuk memindahkan titik warung secara manual.
class _LocationSection extends StatelessWidget {
  const _LocationSection({
    required this.latitude,
    required this.longitude,
    required this.isLocating,
    required this.onUseCurrentLocation,
    required this.onPick,
  });

  final double? latitude;
  final double? longitude;
  final bool isLocating;
  final VoidCallback onUseCurrentLocation;
  final ValueChanged<LatLng> onPick;

  /// Titik awal peta saat warung belum punya lokasi (area kampus ITS).
  static const _kampus = LatLng(-7.2820, 112.7950);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final point = (latitude != null && longitude != null)
        ? LatLng(latitude!, longitude!)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Lokasi Warung di Peta',
          style: textTheme.titleSmall?.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: 4),
        Text(
          point == null
              ? 'Belum diatur. Pembeli belum bisa melihat jarak dan estimasi antar.'
              : 'Titik: ${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}',
          style: textTheme.bodySmall?.copyWith(
            color: point == null ? AppColors.error : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 180,
            child: FlutterMap(
              // Key berubah saat titik berubah supaya peta ikut berpindah.
              key: ValueKey(point),
              options: MapOptions(
                initialCenter: point ?? _kampus,
                initialZoom: point == null ? 15 : 17,
                onTap: (_, tapped) => onPick(tapped),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'eats_b6',
                  maxZoom: 19,
                ),
                if (point != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point,
                        width: 44,
                        height: 44,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.storefront,
                          color: AppColors.primary,
                          size: 36,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: isLocating ? null : onUseCurrentLocation,
          icon: isLocating
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location),
          label: const Text('Pakai Lokasi Saya Sekarang'),
        ),
        Text(
          'Tekan tombol saat berada di warung, atau ketuk peta untuk memilih titik.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
