// lib/screens/edit_profil_screen.dart
// Edit Profil untuk 3 peran: Pembeli, Penjual, Kurir.

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/profile_widgets.dart';

/// Foto bawaan tenant (dari Figma) bila tenant belum punya image_url.
const _tenantPlaceholderAsset = 'assets/images/warung_bu_kris.png';

class EditProfilScreen extends StatefulWidget {
  const EditProfilScreen({super.key});

  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  final _db = Supabase.instance.client;

  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _tenant;
  EatsRole _role = EatsRole.buyer;
  bool _loading = true;
  bool _saving = false;

  // Data pribadi
  final _nameCtrl = TextEditingController();
  final _nrpCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  // Kurir
  static const _vehicleOptions = ['Sepeda Motor', 'Sepeda'];
  String _vehicleType = 'Sepeda Motor';
  final _plateCtrl = TextEditingController();

  // Penjual
  final _tenantNameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _kategoriCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nrpCtrl.dispose();
    _deptCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _plateCtrl.dispose();
    _tenantNameCtrl.dispose();
    _locationCtrl.dispose();
    _kategoriCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final p = await _db.from('profiles').select().eq('id', uid).maybeSingle();
      _profile = p;
      _role = parseRole(p?['role']);

      _nameCtrl.text = p?['full_name'] ?? '';
      _nrpCtrl.text = p?['nrp'] ?? '';
      _deptCtrl.text = p?['departemen'] ?? '';
      _phoneCtrl.text = p?['phone'] ?? '';
      _emailCtrl.text = _db.auth.currentUser?.email ?? '';

      final vt = '${p?['vehicle_type'] ?? ''}'.toLowerCase();
      _vehicleType = vt.contains('motor')
          ? 'Sepeda Motor'
          : (vt.contains('sepeda') ? 'Sepeda' : 'Sepeda Motor');
      _plateCtrl.text = p?['vehicle_plate'] ?? '';

      if (_role == EatsRole.seller) {
        final t =
            await _db.from('tenants').select().eq('owner_id', uid).maybeSingle();
        _tenant = t;
        _tenantNameCtrl.text = t?['name'] ?? '';
        _locationCtrl.text = t?['address'] ?? '';
        _kategoriCtrl.text = t?['description'] ?? '';
      }
    } catch (e) {
      debugPrint('Gagal memuat profil: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return;

    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nama tidak boleh kosong')));
      return;
    }

    setState(() => _saving = true);
    try {
      await _db.from('profiles').update({
        'full_name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        if (_role != EatsRole.seller) 'nrp': _nrpCtrl.text.trim(),
        if (_role != EatsRole.seller) 'departemen': _deptCtrl.text.trim(),
        if (_role == EatsRole.courier) 'vehicle_type': _vehicleType,
        if (_role == EatsRole.courier) 'vehicle_plate': _plateCtrl.text.trim(),
      }).eq('id', uid);

      if (_role == EatsRole.seller) {
        final data = {
          'name': _tenantNameCtrl.text.trim(),
          'address': _locationCtrl.text.trim(),
          'description': _kategoriCtrl.text.trim(),
        };
        if (_tenant != null) {
          await _db.from('tenants').update(data).eq('owner_id', uid);
        } else {
          await _db.from('tenants').insert({'owner_id': uid, ...data});
        }
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isBuyer = _role == EatsRole.buyer;

    return ProfileThemeScope(
      child: Scaffold(
        backgroundColor: kProfileBg,
        appBar: AppBar(
          toolbarHeight: isBuyer ? 71 : 72,
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          shadowColor: AppColors.primary.withValues(alpha: 0.12),
          elevation: isBuyer ? 0 : 3,
          scrolledUnderElevation: isBuyer ? 0 : 3,
          centerTitle: isBuyer,
          titleSpacing: 0,
          leadingWidth: isBuyer ? 60 : 72,
          bottom: isBuyer
              ? const PreferredSize(
                  preferredSize: Size.fromHeight(1),
                  child: Divider(height: 1, color: Color(0xFFE9EAF5)),
                )
              : null,
          leading: Padding(
            padding: EdgeInsets.only(left: isBuyer ? 20 : 16),
            child: Center(
              child: SizedBox(
                width: 40,
                height: 40,
                child: Material(
                  color: kProfileBg,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.arrow_back,
                        color: AppColors.primary, size: 20),
                  ),
                ),
              ),
            ),
          ),
          title: Text(
            'Edit Profile',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
          ),
          actions: [
            Padding(
              padding: EdgeInsets.only(right: isBuyer ? 16 : 12),
              child: TextButton(
                onPressed: _saving ? null : _save,
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Simpan',
                  style: TextStyle(
                    color: isBuyer
                        ? const Color(0xFF3949AB)
                        : AppColors.primary,
                    fontSize: isBuyer ? 14 : 16,
                    fontWeight: isBuyer ? FontWeight.w600 : FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: PhoneFrame(
          child: SingleChildScrollView(
            padding: isBuyer
                ? const EdgeInsets.fromLTRB(20, 20, 20, 24)
                : const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: switch (_role) {
              EatsRole.buyer => _buildBuyer(),
              EatsRole.seller => _buildSeller(),
              EatsRole.courier => _buildCourier(),
            },
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: isBuyer
                ? const Border(top: BorderSide(color: Color(0xFFE9EAF5)))
                : null,
            boxShadow: isBuyer
                ? null
                : [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
          ),
          child: SafeArea(
            top: false,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Padding(
                  padding: isBuyer
                      ? const EdgeInsets.fromLTRB(20, 20, 20, 20)
                      : const EdgeInsets.all(16),
                  child: SaveButton(
                    onPressed: _save,
                    loading: _saving,
                    icon: isBuyer ? Icons.save_rounded : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Pembeli ─────────────────────────

  Widget _buildBuyer() {
    final textTheme = Theme.of(context).textTheme;
    final name = _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Pengguna';
    final nrp = _nrpCtrl.text;
    final dept = _deptCtrl.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileCard(
          radius: 24,
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ProfileAvatar(
                  size: 96,
                  name: name,
                  url: _profile?['avatar_url'] as String?,
                  fallbackAsset: 'assets/images/buyer.png',
                  ringColor: AppColors.surface,
                  ringWidth: 4,
                  ringGap: 0,
                  badge: const Padding(
                    padding: EdgeInsets.only(right: 2, bottom: 1),
                    child: CameraBadge(size: 30),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                name,
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  height: 28 / 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FD),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.workspace_premium_rounded,
                        size: 14, color: AppColors.primary),
                    SizedBox(width: 6),
                    Text(
                      'Pembeli eaTS',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (dept.isNotEmpty || nrp.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  [dept, nrp].where((e) => e.isNotEmpty).join(' • '),
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    height: 20 / 14,
                    color: kProfileGray,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle(
          'Informasi Pribadi',
          barColor: AppColors.primary,
          barHeight: 23,
          gap: 8,
        ),
        const SizedBox(height: 17),
        _personalFields(outlined: true),
      ],
    );
  }

  // ───────────────────────── Kurir ─────────────────────────

  Widget _buildCourier() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeaderCard(),
        const SizedBox(height: 20),
        const Padding(
          padding: EdgeInsets.only(left: 4),
          child: SectionLabel('Informasi Pribadi'),
        ),
        const SizedBox(height: 10),
        ProfileCard(radius: 20, child: _personalFields()),
        const SizedBox(height: 20),
        const Padding(
          padding: EdgeInsets.only(left: 4),
          child: SectionLabel('Informasi Kurir'),
        ),
        const SizedBox(height: 10),
        ProfileCard(
          radius: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jenis Kendaraan',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _vehicleType,
                decoration: profileInputDecoration(),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                items: [
                  for (final v in _vehicleOptions)
                    DropdownMenuItem(value: v, child: Text(v)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _vehicleType = v);
                },
              ),
              const SizedBox(height: 12),
              ProfileField(label: 'Nomor Kendaraan', controller: _plateCtrl),
            ],
          ),
        ),
      ],
    );
  }

  // ───────────────────────── Penjual ─────────────────────────

  Widget _buildSeller() {
    final textTheme = Theme.of(context).textTheme;
    final tenantName =
        _tenantNameCtrl.text.isNotEmpty ? _tenantNameCtrl.text : 'Warung';
    final location = _locationCtrl.text.isNotEmpty ? _locationCtrl.text : '-';
    final kategori = _kategoriCtrl.text;
    final imageUrl = _tenant?['image_url'] as String?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu tenant
        ProfileCard(
          padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
          child: Row(
            children: [
              _tenantPhoto(imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tenantName,
                            style: textTheme.titleMedium?.copyWith(
                              fontSize: 18,
                              height: 26 / 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF7EE),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Aktif',
                            style: TextStyle(
                              color: Color(0xFF4CAF50),
                              fontSize: 10,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      kategori.isEmpty ? location : '$location • $kategori',
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        height: 20 / 12,
                        color: kProfileGray,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Text(
                        'TENANT eaTS',
                        style: TextStyle(
                          color: AppColors.textWhite,
                          fontSize: 10,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Informasi Tenant'),
        const SizedBox(height: 12),
        ProfileCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              ProfileField(label: 'Nama Tenant', controller: _tenantNameCtrl),
              const SizedBox(height: 16),
              ProfileField(label: 'Nama Pemilik', controller: _nameCtrl),
              const SizedBox(height: 16),
              ProfileField(
                label: 'Lokasi Kantin',
                controller: _locationCtrl,
                suffix: const Icon(Icons.home_rounded,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ProfileField(
                      label: 'Nomor WhatsApp',
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ProfileField(
                      label: 'Kategori Makanan',
                      controller: _kategoriCtrl,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Foto tenant 84x84. Urutan: foto dari database -> foto bawaan -> ikon toko.
  /// (Gambar bawaan sudah memuat lencana kamera di pojoknya.)
  Widget _tenantPhoto(String? imageUrl) {
    const size = 84.0;

    Widget withBadge(Widget photo) => SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                top: 0,
                width: 80,
                height: 80,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: photo,
                ),
              ),
              const Positioned(
                right: 0,
                bottom: 0,
                child: CameraBadge(size: 29),
              ),
            ],
          ),
        );

    final placeholder = Container(
      color: kProfileBg,
      child: const Icon(Icons.storefront_rounded,
          color: AppColors.primary, size: 34),
    );

    final asset = Image.asset(
      _tenantPlaceholderAsset,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => withBadge(placeholder),
    );

    if (imageUrl != null && imageUrl.isNotEmpty) {
      return withBadge(
        Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            _tenantPlaceholderAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          ),
        ),
      );
    }
    return asset;
  }

  // ───────────────────── Bagian bersama ─────────────────────

  /// Kartu foto + nama + peran (Pembeli dan Kurir).
  Widget _buildHeaderCard() {
    final textTheme = Theme.of(context).textTheme;
    final name = _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Pengguna';
    final nrp = _nrpCtrl.text;
    final dept = _deptCtrl.text;
    final isCourier = _role == EatsRole.courier;

    return ProfileCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Center(
        child: Column(
          children: [
            ProfileAvatar(
              size: 92,
              name: name,
              url: _profile?['avatar_url'] as String?,
              fallbackAsset: isCourier ? 'assets/images/karir.png' : null,
              ringColor: AppColors.lightBlue,
              badge: const CameraBadge(size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              name,
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            RoleChip(
              label: isCourier ? 'Kurir eaTS' : 'Pembeli eaTS',
              icon: isCourier
                  ? Icons.two_wheeler_rounded
                  : Icons.workspace_premium_rounded,
            ),
            if (dept.isNotEmpty || nrp.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                [dept, nrp].where((e) => e.isNotEmpty).join(' • '),
                style: textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Nama, NRP, Departemen, Email, WhatsApp (Pembeli dan Kurir).
  Widget _personalFields({bool outlined = false}) {
    const gap = SizedBox(height: 17);
    return Column(
      children: [
        ProfileField(
            label: 'Nama Lengkap', controller: _nameCtrl, outlined: outlined),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ProfileField(
                  label: 'NRP', controller: _nrpCtrl, outlined: outlined),
            ),
            const SizedBox(width: 17),
            Expanded(
              child: ProfileField(
                  label: 'Departemen',
                  controller: _deptCtrl,
                  outlined: outlined),
            ),
          ],
        ),
        gap,
        ProfileField(
          label: 'Email ITS',
          controller: _emailCtrl,
          readOnly: true,
          outlined: outlined,
        ),
        gap,
        ProfileField(
          label: 'Nomor WhatsApp',
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          prefixText: '+62  ',
          outlined: outlined,
        ),
      ],
    );
  }
}