// lib/screens/edit_profil_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/app_colors.dart';

class EditProfilScreen extends StatefulWidget {
  const EditProfilScreen({super.key});
  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  final _db = Supabase.instance.client;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _tenant;
  bool _loading = true;
  bool _saving = false;

  final _nameCtrl = TextEditingController();
  final _nrpCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String _vehicleType = 'Sepeda Motor';
  static const _vehicleOptions = ['Sepeda Motor', 'Motor', 'Sepeda', 'Jalan Kaki'];
  final _plateCtrl = TextEditingController();

  final _tenantNameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  String _kategori = 'Indonesian Food';
  final _kategoriCtrl = TextEditingController();

  String _role = 'buyer';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return;
    final p = await _db.from('profiles').select().eq('id', uid).maybeSingle();
    _profile = p;
    _role = p?['role'] ?? 'buyer';
    _nameCtrl.text = p?['full_name'] ?? '';
    _nrpCtrl.text = p?['nrp'] ?? '';
    _deptCtrl.text = p?['departemen'] ?? '';
    _phoneCtrl.text = p?['phone'] ?? '';
    final vt = p?['vehicle_type'] ?? 'Sepeda Motor';
    _vehicleType = _vehicleOptions.contains(vt) ? vt : 'Sepeda Motor';
    _plateCtrl.text = p?['vehicle_plate'] ?? '';

    if (_role == 'seller') {
      final t = await _db.from('tenants').select().eq('owner_id', uid).maybeSingle();
      _tenant = t;
      _tenantNameCtrl.text = t?['name'] ?? '';
      _locationCtrl.text = t?['address'] ?? '';
      _kategori = t?['description'] ?? 'Indonesian Food';
      _kategoriCtrl.text = _kategori;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return;
    try {
      await _db.from('profiles').update({
        'full_name': _nameCtrl.text.trim(),
        'nrp': _nrpCtrl.text.trim(),
        'departemen': _deptCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        if (_role == 'courier') 'vehicle_type': _vehicleType,
        if (_role == 'courier') 'vehicle_plate': _plateCtrl.text.trim(),
      }).eq('id', uid);

      if (_role == 'seller') {
        if (_tenant != null) {
          await _db.from('tenants').update({
            'name': _tenantNameCtrl.text.trim(),
            'address': _locationCtrl.text.trim(),
            'description': _kategoriCtrl.text.trim(),
          }).eq('owner_id', uid);
        } else {
          await _db.from('tenants').insert({
            'owner_id': uid,
            'name': _tenantNameCtrl.text.trim(),
            'address': _locationCtrl.text.trim(),
            'description': _kategoriCtrl.text.trim(),
          });
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: AppColors.primary), onPressed: () => Navigator.pop(context)),
        title: const Text('Edit Profile', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 16)),
        centerTitle: true,
        actions: [
          TextButton(onPressed: _saving ? null : _save, child: const Text('Simpan', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w700))),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          // Profile header — hanya untuk buyer dan courier
          if (_role != 'seller') ...[
            _buildProfileHeader(),
            const SizedBox(height: 16),
          ],
          if (_role == 'buyer') _buildBuyerForm(),
          if (_role == 'courier') _buildCourierForm(),
          if (_role == 'seller') _buildSellerForm(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Simpan Perubahan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }

  Widget _buildProfileHeader() {
    final name = _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Pengguna';
    final nrp = _nrpCtrl.text;
    final dept = _deptCtrl.text;
    final avatarUrl = _profile?['avatar_url'];

    String roleLabel = 'Pembeli eaTS';
    String roleIcon = '👑';
    if (_role == 'courier') { roleLabel = 'Kurir eaTS'; roleIcon = '🏍️'; }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        Stack(children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: AppColors.lightBlue,
            backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
            child: avatarUrl == null ? Text(
              name.trim().split(' ').take(2).map((e) => e.isEmpty ? '' : e[0].toUpperCase()).join(),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primary),
            ) : null,
          ),
          Positioned(bottom: 0, right: 0, child: Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(color: AppColors.warning, shape: BoxShape.circle),
            child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
          )),
        ]),
        const SizedBox(height: 12),
        Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(20)),
          child: Text('$roleIcon $roleLabel', style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        if (dept.isNotEmpty || nrp.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('$dept • $nrp', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ]),
    );
  }

  Widget _buildBuyerForm() {
    final email = _db.auth.currentUser?.email ?? '';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Field(label: 'Nama Lengkap', controller: _nameCtrl),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _Field(label: 'NRP', controller: _nrpCtrl)),
          const SizedBox(width: 10),
          Expanded(child: _Field(label: 'Departemen', controller: _deptCtrl)),
        ]),
        const SizedBox(height: 12),
        _ReadOnlyField(label: 'Email ITS', value: email),
        const SizedBox(height: 12),
        _Field(label: 'Nomor WhatsApp', controller: _phoneCtrl),
      ]),
    );
  }

  Widget _buildCourierForm() {
    final email = _db.auth.currentUser?.email ?? '';
    return Column(children: [
      const Text('INFORMASI PRIBADI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Field(label: 'Nama Lengkap', controller: _nameCtrl),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _Field(label: 'NRP', controller: _nrpCtrl)),
            const SizedBox(width: 10),
            Expanded(child: _Field(label: 'Departemen', controller: _deptCtrl)),
          ]),
          const SizedBox(height: 12),
          _ReadOnlyField(label: 'Email ITS', value: email),
          const SizedBox(height: 12),
          _Field(label: 'Nomor WhatsApp', controller: _phoneCtrl),
        ]),
      ),
      const SizedBox(height: 20),
      const Text('INFORMASI KURIR', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Jenis Kendaraan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A237E))),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _vehicleType,
            style: const TextStyle(fontSize: 14, color: Color(0xFF1A237E), fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF5F6FA),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF1A237E), width: 1.5)),
            ),
            items: _vehicleOptions.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => _vehicleType = v!),
          ),
          const SizedBox(height: 12),
          _Field(label: 'Nomor Kendaraan', controller: _plateCtrl),
        ]),
      ),
    ]);
  }

  Widget _buildSellerForm() {
    final tenantName = _tenantNameCtrl.text.isNotEmpty ? _tenantNameCtrl.text : 'Warung';
    final location = _locationCtrl.text.isNotEmpty ? _locationCtrl.text : '-';
    final imageUrl = _tenant?['image_url'] as String?;

    return Column(children: [
      // Tenant header card dengan foto
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: imageUrl != null && imageUrl.isNotEmpty
              ? Image.network(imageUrl, width: 60, height: 60, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(width: 60, height: 60, color: AppColors.lightBlue,
                    child: const Icon(Icons.storefront, color: AppColors.primary, size: 32)))
              : Container(width: 60, height: 60, color: AppColors.lightBlue,
                  child: const Icon(Icons.storefront, color: AppColors.primary, size: 32)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(tenantName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary))),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(8)),
                child: const Text('Aktif', style: TextStyle(color: AppColors.success, fontSize: 11, fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 2),
            Text('$location • ${_kategoriCtrl.text.isNotEmpty ? _kategoriCtrl.text : _kategori}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(6)),
              child: const Text('TENANT eaTS', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700))),
          ])),
        ]),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Container(width: 4, height: 20, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        const Text('Informasi Tenant', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary)),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Field(label: 'Nama Tenant', controller: _tenantNameCtrl),
          const SizedBox(height: 12),
          _Field(label: 'Nama Pemilik', controller: _nameCtrl),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _Field(label: 'Lokasi Kantin', controller: _locationCtrl)),
            const SizedBox(width: 8),
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.home_rounded, color: AppColors.primary, size: 24)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _Field(label: 'Nomor WhatsApp', controller: _phoneCtrl)),
            const SizedBox(width: 10),
            Expanded(child: _Field(label: 'Kategori Makanan', controller: _kategoriCtrl)),
          ]),
        ]),
      ),
    ]);
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _nrpCtrl.dispose(); _deptCtrl.dispose();
    _phoneCtrl.dispose(); _plateCtrl.dispose();
    _tenantNameCtrl.dispose(); _locationCtrl.dispose(); _kategoriCtrl.dispose();
    super.dispose();
  }
}

// ── Shared form widgets ───────────────────────────────────────────

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.controller});
  final String label;
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A237E))),
    const SizedBox(height: 6),
    TextField(
      controller: controller,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1A237E)),
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFFF5F6FA),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF1A237E), width: 1.5)),
      ),
    ),
  ]);
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A237E))),
    const SizedBox(height: 6),
    Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: const Color(0xFFF5F6FA), borderRadius: BorderRadius.circular(10)),
      child: Text(value, style: const TextStyle(fontSize: 14, color: Color(0xFF9E9E9E))),
    ),
  ]);
}

class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.controller});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Nomor WhatsApp', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A237E))),
    const SizedBox(height: 6),
    Row(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: const BoxDecoration(color: Color(0xFFEEEFF5), borderRadius: BorderRadius.only(topLeft: Radius.circular(10), bottomLeft: Radius.circular(10))),
        child: const Text('+62', style: TextStyle(fontSize: 14, color: Color(0xFF1A237E), fontWeight: FontWeight.w600)),
      ),
      Expanded(child: TextField(
        controller: controller,
        keyboardType: TextInputType.phone,
        style: const TextStyle(fontSize: 14, color: Color(0xFF1A237E)),
        decoration: const InputDecoration(
          filled: true,
          fillColor: Color(0xFFF5F6FA),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.only(topRight: Radius.circular(10), bottomRight: Radius.circular(10)), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.only(topRight: Radius.circular(10), bottomRight: Radius.circular(10)), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.only(topRight: Radius.circular(10), bottomRight: Radius.circular(10)), borderSide: BorderSide(color: Color(0xFF1A237E), width: 1.5)),
        ),
      )),
    ]),
  ]);
}