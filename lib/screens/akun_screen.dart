// lib/screens/akun_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/app_colors.dart';
import 'edit_profil_screen.dart';

enum EatsRole { buyer, seller, courier }

EatsRole _parseRole(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'seller': return EatsRole.seller;
    case 'courier': return EatsRole.courier;
    default: return EatsRole.buyer;
  }
}

String _initials(String name) {
  final p = name.trim().split(RegExp(r'\s+'));
  return p.take(2).map((e) => e.isEmpty ? '' : e[0].toUpperCase()).join();
}

String _fmtRp(num v) {
  if (v >= 1000000) return 'Rp ${(v / 1000000).toStringAsFixed(1).replaceAll('.', ',')}Jt';
  if (v >= 1000) return 'Rp ${(v / 1000).toStringAsFixed(0)}rb';
  return 'Rp ${v.round()}';
}

// ─── Main ────────────────────────────────────────────────────────

class AkunScreen extends StatefulWidget {
  const AkunScreen({super.key, this.onNavTap});
  final ValueChanged<int>? onNavTap;
  @override
  State<AkunScreen> createState() => _AkunScreenState();
}

class _AkunScreenState extends State<AkunScreen> {
  final _db = Supabase.instance.client;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _tenant;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return;
    final p = await _db.from('profiles').select().eq('id', uid).maybeSingle();
    Map<String, dynamic>? t;
    if (_parseRole(p?['role']) == EatsRole.seller) {
      t = await _db.from('tenants').select().eq('owner_id', uid).maybeSingle();
    }
    if (mounted) setState(() { _profile = p; _tenant = t; _loading = false; });
  }

  Future<void> _logout() async {
    await _db.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final role = _parseRole(_profile?['role']);
    switch (role) {
      case EatsRole.seller:
        return _SellerScreen(profile: _profile!, tenant: _tenant, onNavTap: widget.onNavTap, onLogout: _logout);
      case EatsRole.courier:
        return _CourierScreen(profile: _profile!, onNavTap: widget.onNavTap, onLogout: _logout);
      default:
        return _BuyerScreen(profile: _profile!, onNavTap: widget.onNavTap, onLogout: _logout);
    }
  }
}

// ════════════════════════════════════════════════════════════════
// BUYER SCREEN
// ════════════════════════════════════════════════════════════════

class _BuyerScreen extends StatefulWidget {
  const _BuyerScreen({required this.profile, this.onNavTap, required this.onLogout});
  final Map<String, dynamic> profile;
  final ValueChanged<int>? onNavTap;
  final VoidCallback onLogout;
  @override
  State<_BuyerScreen> createState() => _BuyerScreenState();
}

class _BuyerScreenState extends State<_BuyerScreen> {
  final _db = Supabase.instance.client;
  int _orderCount = 0;
  double _totalSpend = 0;
  int _couponCount = 0;
  double _spentToward = 0;
  List<Map<String, dynamic>> _coupons = [];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final uid = _db.auth.currentUser?.id;
    print('=== UID: $uid');
    if (uid == null) return;
    try {
      final orders = await _db.from('orders').select('total_amount').eq('buyer_id', uid);
      print('=== ORDERS COUNT: ${orders.length}');
      double total = 0;
      for (final o in orders) {
        total += ((o['total_amount'] as num?) ?? 0);
      }
      print('=== TOTAL: $total');
      if (mounted) setState(() {
        _orderCount = orders.length;
        _totalSpend = total;
        _couponCount = (total / 10000).floor();
        _spentToward = total % 10000;
      });
    } catch (e) {
      print('=== ERROR: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.profile['full_name'] ?? 'Pengguna';
    final email = _db.auth.currentUser?.email ?? '';
    final avatarUrl = widget.profile['avatar_url'];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Akun Saya', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary)),
                    Icon(Icons.settings_outlined, color: AppColors.primary, size: 26),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // ── Profile row ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Stack(children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppColors.lightBlue,
                        backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                        child: avatarUrl == null ? Text(_initials(name), style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary)) : null,
                      ),
                      Positioned(bottom: 0, right: 0, child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                        child: const Icon(Icons.verified, color: Colors.white, size: 14),
                      )),
                    ]),
                    const SizedBox(width: 14),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      Text(email, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // ── Statistik card ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF1B207A), Color(0xFF414DA8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Row(children: [
                      Text('🏆', style: TextStyle(fontSize: 18)),
                      SizedBox(width: 8),
                      Text('Statistik Pembelianmu', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                    ]),
                    const SizedBox(height: 16),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                      _StatCol('🛍️', '$_orderCount', 'Total Transaksi'),
                      _StatCol('💰', _fmtRp(_totalSpend), 'Total Pembelian'),
                      _StatCol('🎟️', '$_couponCount', 'Kupon Dimiliki'),
                    ]),
                    const SizedBox(height: 14),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Menuju kupon berikutnya', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      Text('${_fmtRp(_spentToward)} / Rp 10.000', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                    ]),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: _spentToward / 10000,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation(AppColors.warning),
                        minHeight: 7,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Setiap kelipatan Rp 10.000 pembelian = 1 kupon undian berhadiah 🎁', style: TextStyle(color: Colors.white60, fontSize: 10)),
                  ]),
                ),
              ),
              const SizedBox(height: 20),
              // ── Kupon Saya ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Kupon Saya', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary)),
                  Text('Lihat Semua →', style: TextStyle(fontSize: 13, color: AppColors.secondary, fontWeight: FontWeight.w600)),
                ]),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 100,
                child: _couponCount == 0
                    ? const Center(child: Text('Belum ada kupon', style: TextStyle(color: AppColors.textSecondary)))
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _couponCount.clamp(0, 5),
                        itemBuilder: (_, i) => Container(
                          width: 90, margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF1B207A), Color(0xFF2D3799)]),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white24, style: BorderStyle.solid),
                          ),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Icon(Icons.confirmation_num, color: AppColors.warning, size: 28),
                            const SizedBox(height: 4),
                            Text('Kupon #${(i + 1).toString().padLeft(3, '0')}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            const Text('Undian\nBerhadiah', style: TextStyle(color: Colors.white60, fontSize: 9), textAlign: TextAlign.center),
                            const SizedBox(height: 4),
                            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(8)),
                              child: const Text('Berlaku', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700))),
                          ]),
                        ),
                      ),
              ),
              const SizedBox(height: 20),
              // ── Menu ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: Column(children: [
                    _MenuItem(icon: Icons.person_outline, label: 'Edit profile', onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfilScreen()));
                    }),
                    _Divider(),
                    _MenuItem(icon: Icons.receipt_long_outlined, label: 'Riwayat Pesanan', onTap: () {}),
                    _Divider(),
                    _MenuItem(icon: Icons.location_on_outlined, label: 'Alamat Saya', onTap: () {}),
                    _Divider(),
                    _MenuItem(icon: Icons.payment_outlined, label: 'Metode Pembayaran', onTap: () {}),
                    _Divider(),
                    _MenuItem(icon: Icons.help_outline, label: 'Hubungi Kami', onTap: () {}),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.error),
                    title: const Text('Keluar', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
                    onTap: widget.onLogout,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 3,
        onTap: widget.onNavTap,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Jelajahi'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_outlined), label: 'Aktivitas'),
          BottomNavigationBarItem(icon: Icon(Icons.local_offer_outlined), label: 'Promo'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Akun'),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// SELLER SCREEN
// ════════════════════════════════════════════════════════════════

class _SellerScreen extends StatelessWidget {
  const _SellerScreen({required this.profile, this.tenant, this.onNavTap, required this.onLogout});
  final Map<String, dynamic> profile;
  final Map<String, dynamic>? tenant;
  final ValueChanged<int>? onNavTap;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final name = profile['full_name'] ?? 'Penjual';
    final tenantName = tenant?['name'] ?? 'Warung';
    final avatarUrl = profile['avatar_url'];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(children: [
            // ── Blue header ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF1B207A), Color(0xFF414DA8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.edit, color: Colors.white, size: 18),
                  ),
                ]),
                const SizedBox(height: 8),
                Stack(children: [
                  CircleAvatar(
                    radius: 38,
                    backgroundColor: AppColors.lightBlue,
                    backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                    child: avatarUrl == null ? Text(_initials(name), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary)) : null,
                  ),
                  Positioned(bottom: 0, right: 0, child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: AppColors.warning, shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                  )),
                ]),
                const SizedBox(height: 10),
                Text(name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(tenantName, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.warning, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Penjual', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ]),
            ),
            // ── Stats card ──
            Transform.translate(
              offset: const Offset(0, -20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _StatColDark('127', 'Total Pesanan'),
                    VerticalDivider(width: 1),
                    _StatColDark('4.8 ⭐', 'Rating'),
                    VerticalDivider(width: 1),
                    _StatColDark('2,4Jt', 'Bulan Ini'),
                  ]),
                ),
              ),
            ),
            // ── Menu ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text('PENGATURAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
                ),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: Column(children: [
                    _MenuItem(icon: Icons.person_outline, label: 'Edit Profil', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfilScreen()))),
                    _Divider(),
                    _MenuItem(icon: Icons.storefront_outlined, label: 'Pengaturan Warung', onTap: () {}),
                    _Divider(),
                    _MenuItem(icon: Icons.account_balance_outlined, label: 'Rekening Bank', onTap: () {}),
                    _Divider(),
                    _MenuItem(icon: Icons.bar_chart_outlined, label: 'Laporan Penjualan', onTap: () {}),
                    _Divider(),
                    _MenuItem(icon: Icons.help_outline, label: 'Bantuan', onTap: () {}),
                  ]),
                ),
                const SizedBox(height: 12),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    leading: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 20)),
                    title: const Text('Keluar', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.chevron_right, color: AppColors.error),
                    onTap: onLogout,
                  ),
                ),
                const SizedBox(height: 20),
                const Center(child: Text('eaTS v2.0 · Seller', style: TextStyle(color: AppColors.textSecondary, fontSize: 12))),
                const Center(child: Text('✦ ✦ ✦', style: TextStyle(color: AppColors.textSecondary, fontSize: 12))),
              ]),
            ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 2,
        onTap: onNavTap,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.receipt_outlined), label: 'Pesanan'),
          BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), label: 'Outlet'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Akun'),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// COURIER SCREEN
// ════════════════════════════════════════════════════════════════

class _CourierScreen extends StatelessWidget {
  const _CourierScreen({required this.profile, this.onNavTap, required this.onLogout});
  final Map<String, dynamic> profile;
  final ValueChanged<int>? onNavTap;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final name = profile['full_name'] ?? 'Kurir';
    final plate = profile['vehicle_plate'] ?? '-';
    final avatarUrl = profile['avatar_url'];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(children: [
            // ── Blue header ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 40),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF1B207A), Color(0xFF414DA8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              child: Column(children: [
                Stack(children: [
                  CircleAvatar(
                    radius: 38,
                    backgroundColor: Colors.white24,
                    backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                    child: avatarUrl == null ? Text(_initials(name), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)) : null,
                  ),
                  Positioned(bottom: 0, right: 0, child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: AppColors.warning, shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                  )),
                ]),
                const SizedBox(height: 12),
                Text(name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(plate, style: const TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 1.5)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Kurir', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ]),
            ),
            // ── Stats card ──
            Transform.translate(
              offset: const Offset(0, -20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _StatColDark('89', 'Total Antar'),
                    VerticalDivider(width: 1),
                    _StatColDark('4.9 ⭐', 'Rating'),
                    VerticalDivider(width: 1),
                    _StatColDark('1,2Jt', 'Bulan Ini'),
                  ]),
                ),
              ),
            ),
            // ── Menu ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text('PENGATURAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
                ),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: Column(children: [
                    _MenuItem(icon: Icons.person_outline, label: 'Edit Profil', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfilScreen()))),
                    _Divider(),
                    _MenuItem(icon: Icons.account_balance_outlined, label: 'Rekening Penarikan', onTap: () {}),
                    _Divider(),
                    _MenuItem(icon: Icons.trending_up_outlined, label: 'Riwayat Penghasilan', onTap: () {}),
                    _Divider(),
                    _MenuItem(icon: Icons.notifications_outlined, label: 'Pengaturan Notifikasi', onTap: () {}, badge: 3),
                    _Divider(),
                    _MenuItem(icon: Icons.help_outline, label: 'Bantuan', onTap: () {}),
                  ]),
                ),
                const SizedBox(height: 12),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    leading: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 20)),
                    title: const Text('Keluar', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.chevron_right, color: AppColors.error),
                    onTap: onLogout,
                  ),
                ),
                const SizedBox(height: 20),
                Center(child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    CircleAvatar(radius: 5, backgroundColor: AppColors.success),
                    SizedBox(width: 6),
                    Text('Online sekarang', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                )),
                const SizedBox(height: 10),
                const Center(child: Text('eaTS v2.0 · Kurir', style: TextStyle(color: AppColors.textSecondary, fontSize: 12))),
                const Center(child: Text('✦ ✦ ✦', style: TextStyle(color: AppColors.textSecondary, fontSize: 12))),
              ]),
            ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 2,
        onTap: onNavTap,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.assignment_outlined), label: 'Tugas'),
          BottomNavigationBarItem(icon: Icon(Icons.info_outline), label: 'Aktivitas'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Akun'),
        ],
      ),
    );
  }
}

// ── Shared Widgets ───────────────────────────────────────────────

class _StatCol extends StatelessWidget {
  const _StatCol(this.emoji, this.value, this.label);
  final String emoji, value, label;
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(emoji, style: const TextStyle(fontSize: 22)),
    const SizedBox(height: 4),
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
    Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
  ]);
}

class _StatColDark extends StatelessWidget {
  const _StatColDark(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary)),
    const SizedBox(height: 2),
    Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
  ]);
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.icon, required this.label, required this.onTap, this.badge});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int? badge;
  @override
  Widget build(BuildContext context) => ListTile(
    leading: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: Colors.white, size: 20),
    ),
    title: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary)),
    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
      if (badge != null) Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(10)),
        child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
      ),
      const Icon(Icons.chevron_right, color: AppColors.textSecondary),
    ]),
    onTap: onTap,
  );
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Divider(height: 1, indent: 56, color: AppColors.border);
}