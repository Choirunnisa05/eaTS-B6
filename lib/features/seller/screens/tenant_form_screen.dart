import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/seller_provider.dart';
import '../utils/photo_picker.dart';
import '../widgets/menu_image.dart';

/// Halaman Edit Warung: nama, deskripsi, alamat, telepon, dan foto warung.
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
  bool _isSaving = false;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    final tenant = context.read<SellerProvider>().tenant;
    _nameController = TextEditingController(text: tenant?.name ?? '');
    _descriptionController = TextEditingController(text: tenant?.description ?? '');
    _addressController = TextEditingController(text: tenant?.address ?? '');
    _phoneController = TextEditingController(text: tenant?.phone ?? '');
    _imageUrl = tenant?.imageUrl;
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
                  const SizedBox(height: 8),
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
