import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../models/seller_menu.dart';
import '../providers/seller_provider.dart';
import '../utils/photo_picker.dart';
import '../widgets/menu_image.dart';

/// Halaman Tambah Menu dan Edit Menu (laporan Bab 2.2.8.2 - 2.2.8.5).
///
/// Dibuka dengan Navigator.push dari halaman Outlet. Setelah disimpan atau
/// dihapus, halaman ditutup dengan Navigator.pop dan mengirim pesan hasil.
///
/// - `MenuFormScreen()` untuk menu baru (form kosong).
/// - `MenuFormScreen(menu: menu)` untuk mengubah menu yang sudah ada.
class MenuFormScreen extends StatefulWidget {
  const MenuFormScreen({super.key, this.menu});

  final SellerMenu? menu;

  @override
  State<MenuFormScreen> createState() => _MenuFormScreenState();
}

class _MenuFormScreenState extends State<MenuFormScreen> {
  /// Pilihan kategori. Sesuaikan dengan kesepakatan kelompok.
  static const _kategoriBawaan = ['Nasi', 'Mie', 'Lauk', 'Camilan', 'Minuman'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _prepTimeController;

  // Ephemeral state: cukup disimpan di halaman ini (materi Week 4).
  late int _stock;
  late bool _isAvailable;
  String? _category;
  String? _imageUrl;
  bool _isSaving = false;
  bool _isUploading = false;

  bool get _isEdit => widget.menu != null;

  List<String> get _kategoriPilihan {
    final current = widget.menu?.category ?? '';
    return [
      ..._kategoriBawaan,
      if (current.isNotEmpty && !_kategoriBawaan.contains(current)) current,
    ];
  }

  @override
  void initState() {
    super.initState();
    final menu = widget.menu;
    _nameController = TextEditingController(text: menu?.name ?? '');
    _descriptionController = TextEditingController(text: menu?.description ?? '');
    _priceController = TextEditingController(text: menu == null ? '' : '${menu.price}');
    _prepTimeController = TextEditingController(text: '${menu?.preparationTime ?? 10}');
    _stock = menu?.stock ?? 0;
    _isAvailable = menu?.isAvailable ?? true;
    _category = (menu?.category.isNotEmpty ?? false) ? menu!.category : null;
    _imageUrl = menu?.imageUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _prepTimeController.dispose();
    super.dispose();
  }

  void _setStock(int value) => setState(() => _stock = value.clamp(0, 9999));

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final provider = context.read<SellerProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final base = widget.menu ?? const SellerMenu(id: '', tenantId: '', name: '', price: 0);
    final menu = base.copyWith(
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      price: int.parse(_priceController.text),
      preparationTime: int.parse(_prepTimeController.text),
      category: _category ?? '',
      stock: _stock,
      isAvailable: _isAvailable,
      imageUrl: _imageUrl,
    );

    setState(() => _isSaving = true);
    try {
      if (_isEdit) {
        await provider.saveMenu(menu);
      } else {
        await provider.addMenu(menu);
      }
      navigator.pop(_isEdit ? 'Perubahan "${menu.name}" disimpan' : '"${menu.name}" ditambahkan');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan menu: $e')));
    }
  }

  Future<void> _confirmDelete() async {
    final menu = widget.menu;
    if (menu == null || _isSaving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Hapus menu?'),
        content: const Text('Apakah kamu yakin ingin menghapus menu ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<SellerProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _isSaving = true);
    try {
      await provider.deleteMenu(menu.id);
      navigator.pop('"${menu.name}" dihapus');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus menu: $e')));
    }
  }

  /// Pilih foto dari galeri, unggah ke Supabase Storage, lalu simpan URL-nya.
  /// URL baru masuk ke database saat tombol Simpan/Tambah Menu ditekan.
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          _isEdit ? 'Edit Menu' : 'Tambah Menu',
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
            _PhotoSection(
              imageUrl: _imageUrl,
              isUploading: _isUploading,
              onChangePhoto: _changePhoto,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Labeled(
                    label: 'Nama Menu',
                    child: TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(hintText: 'Contoh: Nasi Ayam Geprek'),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Nama menu wajib diisi' : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Labeled(
                    label: 'Deskripsi',
                    child: TextFormField(
                      controller: _descriptionController,
                      minLines: 3,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Jelaskan isi dan rasa menu',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Labeled(
                          label: 'Harga',
                          child: TextFormField(
                            controller: _priceController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: InputDecoration(
                              prefixText: 'Rp  ',
                              prefixStyle: textTheme.bodyLarge?.copyWith(
                                color: const Color(0xFF454652),
                                fontWeight: FontWeight.w700,
                              ),
                              hintText: '0',
                            ),
                            validator: (v) {
                              final harga = int.tryParse(v ?? '');
                              if (harga == null || harga <= 0) return 'Isi harga';
                              return null;
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _Labeled(
                          label: 'Kategori',
                          child: DropdownButtonFormField<String>(
                            initialValue: _category,
                            isExpanded: true,
                            hint: const Text('Pilih'),
                            items: [
                              for (final k in _kategoriPilihan)
                                DropdownMenuItem(value: k, child: Text(k)),
                            ],
                            onChanged: (v) => setState(() => _category = v),
                            validator: (v) => v == null ? 'Pilih kategori' : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _Labeled(
                    label: 'Waktu Persiapan',
                    child: TextFormField(
                      controller: _prepTimeController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        suffixText: 'menit',
                        helperText: 'Perkiraan lama menyiapkan satu porsi',
                      ),
                      validator: (v) {
                        final menit = int.tryParse(v ?? '');
                        if (menit == null || menit <= 0) return 'Isi waktu persiapan';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  _StockCard(stock: _stock, onChanged: _setStock),
                  const SizedBox(height: 24),
                  _AvailabilityTile(
                    value: _isAvailable,
                    onChanged: (v) => setState(() => _isAvailable = v),
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: 24),
                    const Divider(color: Color(0x33C6C5D4)),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: _isSaving ? null : _confirmDelete,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Hapus Menu'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.error,
                        side: BorderSide(color: colors.error, width: 2),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: Color(0x1AC6C5D4))),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: FilledButton(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Tambah Menu'),
            ),
          ),
        ),
      ),
    );
  }
}

/// Label tebal di atas setiap kolom isian.
class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _PhotoSection extends StatelessWidget {
  const _PhotoSection({
    required this.imageUrl,
    required this.onChangePhoto,
    this.isUploading = false,
  });

  final String? imageUrl;
  final VoidCallback onChangePhoto;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 180,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: const Color(0xFFDFE8FF),
            child: MenuImage(
              imageUrl: imageUrl,
              borderRadius: 0,
              placeholderIcon: Icons.add_a_photo_outlined,
            ),
          ),
          if (isUploading)
            const ColoredBox(
              color: Color(0x66000000),
              child: Center(child: CircularProgressIndicator(color: Colors.white)),
            ),
          Positioned(
            right: 16,
            bottom: 16,
            child: Material(
              color: const Color(0xE6FFFFFF),
              shape: const StadiumBorder(),
              elevation: 2,
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: isUploading ? null : onChangePhoto,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_camera_outlined, size: 18, color: AppColors.textPrimary),
                      const SizedBox(width: 8),
                      Text(
                        'Ganti Foto',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu "Stok Tersedia" (laporan Bab 2.2.8.4).
class _StockCard extends StatelessWidget {
  const _StockCard({required this.stock, required this.onChanged});

  final int stock;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x1A4555B7)),
        boxShadow: const [
          BoxShadow(color: Color(0x141B207A), blurRadius: 6, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text('Stok Tersedia', style: textTheme.titleLarge)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xCCFFFFFF),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0x33C6C5D4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Real-time',
                      style: textTheme.labelMedium?.copyWith(
                        color: const Color(0xFF065F46),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filled(
                onPressed: stock > 0 ? () => onChanged(stock - 1) : null,
                icon: const Icon(Icons.remove),
                tooltip: 'Kurangi stok',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  fixedSize: const Size(48, 48),
                ),
              ),
              SizedBox(
                width: 96,
                child: Column(
                  children: [
                    Text(
                      '$stock',
                      style: textTheme.headlineLarge?.copyWith(height: 1),
                    ),
                    Text(
                      'porsi',
                      style: textTheme.bodySmall?.copyWith(color: const Color(0xFF454652)),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                onPressed: () => onChanged(stock + 1),
                icon: const Icon(Icons.add),
                tooltip: 'Tambah stok',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  fixedSize: const Size(48, 48),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final n in const [5, 10, 20])
                ActionChip(
                  label: Text('+ $n'),
                  onPressed: () => onChanged(stock + n),
                  backgroundColor: const Color(0xFFD7E2FF),
                  side: const BorderSide(color: Color(0x0D1B207A)),
                  shape: const StadiumBorder(),
                  labelStyle: textTheme.labelLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ActionChip(
            label: const Text('Reset ke 0'),
            onPressed: stock > 0 ? () => onChanged(0) : null,
            backgroundColor: colors.errorContainer,
            side: BorderSide.none,
            shape: const StadiumBorder(),
            labelStyle: textTheme.labelLarge?.copyWith(
              color: colors.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Stok 0: menu tetap tampil dengan label Habis. '
            'Untuk menyembunyikan menu, matikan "Tampilkan Menu".',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _AvailabilityTile extends StatelessWidget {
  const _AvailabilityTile({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0x1AC6C5D4)),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Text(
          'Tampilkan Menu',
          style: textTheme.titleMedium?.copyWith(color: AppColors.primary),
        ),
        subtitle: Text(
          'Nonaktifkan untuk menyembunyikan dari aplikasi',
          style: textTheme.bodySmall?.copyWith(color: const Color(0xFF454652)),
        ),
        activeTrackColor: AppColors.primary,
        thumbColor: const WidgetStatePropertyAll(Colors.white),
      ),
    );
  }
}
