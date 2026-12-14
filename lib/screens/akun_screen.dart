// lib/screens/akun_screen.dart
// Halaman Akun untuk 3 peran: Pembeli, Penjual, Kurir.

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/profile_widgets.dart';
import 'edit_profil_screen.dart';
import 'pengaturan_screen.dart';

/// 426000 -> "Rp 426rb", 2400000 -> "Rp 2,4Jt".
String _ringkas(num v) {
  if (v >= 1000000) {
    return 'Rp ${(v / 1000000).toStringAsFixed(1).replaceAll('.', ',')}Jt';
  }
  if (v >= 1000) return 'Rp ${(v / 1000).round()}rb';
  return 'Rp ${v.round()}';
}

/// Menu yang fiturnya belum dibuat: beri tahu pengguna, jangan diam saja.
void _segeraHadir(BuildContext context, String fitur) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$fitur segera hadir.')));
}

// ════════════════════════════════════════════════════════════
// AkunScreen: memuat profil lalu memilih tampilan sesuai peran
// ════════════════════════════════════════════════════════════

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
  List<_StatItem> _roleStats = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final p = await _db.from('profiles').select().eq('id', uid).maybeSingle();
      Map<String, dynamic>? t;
      final role = parseRole(p?['role']);
      if (role == EatsRole.seller) {
        t = await _db.from('tenants').select().eq('owner_id', uid).maybeSingle();
      }
      final stats = await _loadRoleStats(role, uid, t);
      if (!mounted) return;
      setState(() {
        _profile = p;
        _tenant = t;
        _roleStats = stats;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  /// Statistik asli dari tabel orders/reviews untuk Penjual dan Kurir.
  /// Kalau gagal dimuat (mis. RLS), statistik tampil "-" dan layar tetap bisa dipakai.
  Future<List<_StatItem>> _loadRoleStats(
    EatsRole role,
    String uid,
    Map<String, dynamic>? tenant,
  ) async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month).toUtc().toIso8601String();
    try {
      if (role == EatsRole.seller) {
        final tenantId = tenant?['id'];
        if (tenantId == null) return _emptyStats(seller: true);
        final orders = await _db
            .from('orders')
            .select('status, total_amount, created_at')
            .eq('tenant_id', tenantId);
        final reviews = await _db
            .from('reviews')
            .select('rating')
            .eq('tenant_id', tenantId);
        final ratings = reviews
            .map((r) => (r['rating'] as num?)?.toDouble())
            .whereType<double>()
            .toList();
        final monthRevenue = orders
            .where((o) =>
                o['status'] == 'delivered' &&
                '${o['created_at']}'.compareTo(monthStart) >= 0)
            .fold<double>(
                0, (sum, o) => sum + ((o['total_amount'] as num?) ?? 0));
        return [
          _StatItem('${orders.length}', 'Total Pesanan'),
          _StatItem(
            ratings.isEmpty
                ? '-'
                : (ratings.reduce((a, b) => a + b) / ratings.length)
                    .toStringAsFixed(1),
            'Rating',
            star: true,
          ),
          _StatItem(_ringkas(monthRevenue).replaceFirst('Rp ', ''), 'Bulan Ini'),
        ];
      }
      if (role == EatsRole.courier) {
        final orders = await _db
            .from('orders')
            .select('status, delivery_fee, created_at')
            .eq('courier_id', uid)
            .eq('status', 'delivered');
        final monthFee = orders
            .where((o) => '${o['created_at']}'.compareTo(monthStart) >= 0)
            .fold<double>(
                0, (sum, o) => sum + ((o['delivery_fee'] as num?) ?? 0));
        return [
          _StatItem('${orders.length}', 'Total Antar'),
          const _StatItem('-', 'Rating', star: true),
          _StatItem(_ringkas(monthFee).replaceFirst('Rp ', ''), 'Bulan Ini'),
        ];
      }
    } catch (e) {
      debugPrint('Gagal memuat statistik akun: $e');
      return _emptyStats(seller: role == EatsRole.seller);
    }
    return const [];
  }

  List<_StatItem> _emptyStats({required bool seller}) => [
        _StatItem('-', seller ? 'Total Pesanan' : 'Total Antar'),
        const _StatItem('-', 'Rating', star: true),
        const _StatItem('-', 'Bulan Ini'),
      ];

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PengaturanScreen()),
    );
  }

  Future<void> _openEdit() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const EditProfilScreen()),
    );
    if (mounted) _load(); // muat ulang setelah kembali dari Edit Profil
  }

  Future<void> _logout() async {
    // Tutup halaman yang masih terbuka (mis. Edit Profil) lalu keluar.
    // EatsAuthGate mendengar perubahan sesi dan kembali ke halaman login.
    Navigator.of(context).popUntil((route) => route.isFirst);
    await _db.auth.signOut();
  }

  @override
  Widget build(BuildContext context) =>
      ProfileThemeScope(child: _content(context));

  Widget _content(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_profile == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _error ?? 'Profil tidak ditemukan.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                OutlinedButton(onPressed: _logout, child: const Text('Keluar')),
              ],
            ),
          ),
        ),
      );
    }

    switch (parseRole(_profile!['role'])) {
      case EatsRole.seller:
        return _SellerView(
          profile: _profile!,
          tenant: _tenant,
          stats: _roleStats,
          onNavTap: widget.onNavTap,
          onEdit: _openEdit,
          onSettings: _openSettings,
          onLogout: _logout,
        );
      case EatsRole.courier:
        return _CourierView(
          profile: _profile!,
          stats: _roleStats,
          onNavTap: widget.onNavTap,
          onEdit: _openEdit,
          onSettings: _openSettings,
          onLogout: _logout,
        );
      case EatsRole.buyer:
        return _BuyerView(
          profile: _profile!,
          onNavTap: widget.onNavTap,
          onEdit: _openEdit,
          onSettings: _openSettings,
          onLogout: _logout,
        );
    }
  }
}

// ════════════════════════════════════════════════════════════
// PEMBELI
// ════════════════════════════════════════════════════════════

class _BuyerView extends StatefulWidget {
  const _BuyerView({
    required this.profile,
    required this.onEdit,
    required this.onSettings,
    required this.onLogout,
    this.onNavTap,
  });

  final Map<String, dynamic> profile;
  final VoidCallback onEdit;
  final VoidCallback onSettings;
  final VoidCallback onLogout;
  final ValueChanged<int>? onNavTap;

  @override
  State<_BuyerView> createState() => _BuyerViewState();
}

class _BuyerViewState extends State<_BuyerView> {
  final _db = Supabase.instance.client;
  int _orderCount = 0;
  double _totalSpend = 0;

  // 1 kupon undian untuk setiap kelipatan Rp 10.000 pembelian.
  int get _couponCount => (_totalSpend / 10000).floor();
  double get _spentToward => _totalSpend % 10000;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final rows =
          await _db.from('orders').select('total_amount').eq('buyer_id', uid);
      double total = 0;
      for (final o in rows) {
        total += (o['total_amount'] as num?)?.toDouble() ?? 0;
      }
      if (!mounted) return;
      setState(() {
        _orderCount = rows.length;
        _totalSpend = total;
      });
    } catch (e) {
      debugPrint('Gagal memuat statistik pembeli: $e');
    }
  }

  static const _navy = AppColors.primary;
  static const _ink = AppColors.primary;
  static const _sky = Color(0xFF90CAF9);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = (widget.profile['full_name'] ?? 'Pengguna') as String;
    final email = _db.auth.currentUser?.email ?? '';
    final avatarUrl = widget.profile['avatar_url'] as String?;

    final entries = [
      _MenuEntry(Icons.person_rounded, 'Edit Profile', widget.onEdit,
          tileWidth: 33),
      // Riwayat pesanan = tab Aktivitas (indeks 1) milik navigasi pembeli.
      _MenuEntry(Icons.receipt_long_outlined, 'Riwayat Pesanan',
          () => widget.onNavTap?.call(1),
          tileWidth: 34),
      _MenuEntry(Icons.location_on_outlined, 'Alamat Saya',
          () => _segeraHadir(context, 'Alamat Saya'),
          tileWidth: 32),
      _MenuEntry(Icons.payments_outlined, 'Metode Pembayaran',
          () => _segeraHadir(context, 'Metode Pembayaran'),
          tileWidth: 38),
      _MenuEntry(Icons.settings_outlined, 'Pengaturan', widget.onSettings,
          tileWidth: 36),
    ];

    return Scaffold(
      backgroundColor: kBuyerBg,
      body: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 19, bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Judul + ikon pengaturan
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Akun Saya',
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: 20,
                          height: 28 / 20,
                          fontWeight: FontWeight.w800,
                          color: _navy,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Pengaturan',
                        onPressed: widget.onSettings,
                        icon: const Icon(Icons.settings_rounded,
                            color: _navy, size: 24),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 41),

                // Foto + nama + email
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      ProfileAvatar(
                        size: 80,
                        name: name,
                        url: avatarUrl,
                        fallbackAsset: 'assets/images/buyer.png',
                        ringColor: const Color(0xFFDFE8FF),
                        ringWidth: 4,
                        ringGap: 0,
                        badge: Container(
                          width: 25,
                          height: 25,
                          margin: const EdgeInsets.only(right: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4555B7),
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: AppColors.surface, width: 2),
                          ),
                          child: const Icon(Icons.verified,
                              size: 15, color: AppColors.textWhite),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleLarge?.copyWith(
                                fontSize: 20,
                                height: 28 / 20,
                                fontWeight: FontWeight.w800,
                                color: _ink,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                fontSize: 14,
                                height: 20 / 14,
                                color: const Color(0xFF5B5C68),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildStatsCard(textTheme),
                ),
                const SizedBox(height: 32),

                // Kupon Saya
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Kupon Saya',
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 14,
                          height: 20 / 14,
                          fontWeight: FontWeight.w700,
                          color: _navy,
                        ),
                      ),
                      Text(
                        'Lihat Semua →',
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          height: 20 / 11,
                          fontWeight: FontWeight.w500,
                          color: _sky,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _buildCoupons(textTheme),
                const SizedBox(height: 33),

                // Menu
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ProfileCard(
                    padding: EdgeInsets.zero,
                    child: _BuyerMenuList(entries: entries),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _BuyerLogoutTile(onTap: widget.onLogout),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: ProfileBottomNav(
        buyerStyle: true,
        currentIndex: 3,
        onTap: widget.onNavTap,
        items: const [
          (Icons.home_rounded, 'Jelajahi'),
          (Icons.receipt_long_rounded, 'Aktivitas'),
          (Icons.confirmation_number_rounded, 'Promo'),
          (Icons.person_rounded, 'Akun'),
        ],
      ),
    );
  }

  Widget _buildStatsCard(TextTheme textTheme) {
    const line = Color(0xFF2B3897);

    Widget stat(int flex, String emoji, String value, String label) =>
        Expanded(
          flex: flex,
          child: Column(
            children: [
              SizedBox(
                height: 24,
                child: Text(emoji,
                    style: const TextStyle(fontSize: 20, height: 1.2)),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                maxLines: 1,
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.textWhite,
                  fontSize: 20,
                  height: 26 / 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: _sky,
                  fontSize: 10,
                  height: 14 / 10,
                ),
              ),
            ],
          ),
        );

    Widget vline() => Container(width: 1, height: 71, color: line);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 20,
            child: Row(
              children: [
                const Icon(Icons.emoji_events_rounded,
                    color: AppColors.warning, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Statistik Pembelianmu',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.textWhite,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: line),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              stat(109, '🛍️', '$_orderCount', 'Total Transaksi'),
              vline(),
              stat(100, '💰', _ringkas(_totalSpend), 'Total Pembelian'),
              vline(),
              stat(109, '🎟️', '$_couponCount', 'Kupon Dimiliki'),
            ],
          ),
          const SizedBox(height: 23),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Menuju kupon berikutnya',
                style: textTheme.bodySmall
                    ?.copyWith(color: _sky, fontSize: 10, height: 14 / 10),
              ),
              Text(
                '${_ringkas(_spentToward)} / Rp 10.000',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textWhite,
                  fontSize: 10,
                  height: 14 / 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 7,
              color: const Color(0xFF3949AB),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (_spentToward / 10000).clamp(0.0, 1.0),
                child: Container(color: AppColors.warning),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Setiap kelipatan Rp 10.000 pembelian = 1 kupon undian berhadiah🎁',
            style: textTheme.bodySmall?.copyWith(
              color: _sky,
              fontSize: 9,
              height: 13 / 9,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoupons(TextTheme textTheme) {
    if (_couponCount == 0) {
      return SizedBox(
        height: 80,
        child: Center(
          child: Text('Belum ada kupon', style: textTheme.bodySmall),
        ),
      );
    }
    final count = _couponCount > 5 ? 5 : _couponCount;
    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (_, i) => _CouponCard(number: i + 1),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// PENJUAL
// ════════════════════════════════════════════════════════════

class _SellerView extends StatelessWidget {
  const _SellerView({
    required this.profile,
    required this.stats,
    required this.onEdit,
    required this.onSettings,
    required this.onLogout,
    this.tenant,
    this.onNavTap,
  });

  final Map<String, dynamic> profile;
  final Map<String, dynamic>? tenant;
  final List<_StatItem> stats;
  final VoidCallback onEdit;
  final VoidCallback onSettings;
  final VoidCallback onLogout;
  final ValueChanged<int>? onNavTap;

  @override
  Widget build(BuildContext context) {
    return _RoleProfileView(
      name: (profile['full_name'] ?? 'Penjual') as String,
      subtitle: (tenant?['name'] ?? 'Warung') as String,
      avatarUrl: profile['avatar_url'] as String?,
      badgeLabel: 'Penjual',
      badgeColor: AppColors.warning,
      badgeTextColor: AppColors.primary,
      showEditButton: true,
      onEdit: onEdit,
      stats: stats,
      entries: [
        _MenuEntry(Icons.school_rounded, 'Edit Profil', onEdit),
        // Data warung (nama, alamat, telepon) diubah lewat Edit Profil.
        _MenuEntry(Icons.storefront_rounded, 'Pengaturan Warung', onEdit),
        _MenuEntry(Icons.account_balance_rounded, 'Rekening Bank',
            () => _segeraHadir(context, 'Rekening Bank')),
        _MenuEntry(Icons.bar_chart_rounded, 'Laporan Penjualan',
            () => _segeraHadir(context, 'Laporan Penjualan')),
        _MenuEntry(Icons.settings_rounded, 'Pengaturan', onSettings),
      ],
      footerLabel: 'eaTS v2.0 · Seller',
      navItems: const [
        (Icons.receipt_long_rounded, 'Pesanan'),
        (Icons.storefront_rounded, 'Outlet'),
        (Icons.person_rounded, 'Akun'),
      ],
      onNavTap: onNavTap,
      onLogout: onLogout,
    );
  }
}

// ════════════════════════════════════════════════════════════
// KURIR
// ════════════════════════════════════════════════════════════

class _CourierView extends StatelessWidget {
  const _CourierView({
    required this.profile,
    required this.stats,
    required this.onEdit,
    required this.onSettings,
    required this.onLogout,
    this.onNavTap,
  });

  final Map<String, dynamic> profile;
  final List<_StatItem> stats;
  final VoidCallback onEdit;
  final VoidCallback onSettings;
  final VoidCallback onLogout;
  final ValueChanged<int>? onNavTap;

  @override
  Widget build(BuildContext context) {
    return _RoleProfileView(
      name: (profile['full_name'] ?? 'Kurir') as String,
      subtitle: (profile['vehicle_plate'] ?? '-') as String,
      subtitleSpaced: true,
      avatarUrl: profile['avatar_url'] as String?,
      badgeLabel: 'Kurir',
      badgeColor: AppColors.success,
      badgeTextColor: AppColors.textWhite,
      showEditButton: false,
      onEdit: onEdit,
      stats: stats,
      entries: [
        _MenuEntry(Icons.school_rounded, 'Edit Profil', onEdit),
        _MenuEntry(Icons.account_balance_rounded, 'Rekening Penarikan',
            () => _segeraHadir(context, 'Rekening Penarikan')),
        // Riwayat penghasilan = tab Aktivitas (indeks 1) milik navigasi kurir.
        _MenuEntry(Icons.show_chart_rounded, 'Riwayat Penghasilan',
            () => onNavTap?.call(1)),
        _MenuEntry(Icons.settings_rounded, 'Pengaturan', onSettings),
      ],
      extraFooter: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(radius: 4, backgroundColor: AppColors.success),
            SizedBox(width: 6),
            Text(
              'Online sekarang',
              style: TextStyle(
                color: AppColors.success,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      footerLabel: 'eaTS v2.0 · Kurir',
      navItems: const [
        (Icons.assignment_rounded, 'Tugas'),
        (Icons.info_rounded, 'Aktivitas'),
        (Icons.person_rounded, 'Akun'),
      ],
      onNavTap: onNavTap,
      onLogout: onLogout,
    );
  }
}

// ════════════════════════════════════════════════════════════
// Tampilan bersama Penjual dan Kurir (header biru + statistik)
// ════════════════════════════════════════════════════════════

class _StatItem {
  const _StatItem(this.value, this.label, {this.star = false});
  final String value;
  final String label;
  final bool star;
}

class _RoleProfileView extends StatelessWidget {
  const _RoleProfileView({
    required this.name,
    required this.subtitle,
    required this.avatarUrl,
    required this.badgeLabel,
    required this.badgeColor,
    required this.badgeTextColor,
    required this.showEditButton,
    required this.onEdit,
    required this.stats,
    required this.entries,
    required this.footerLabel,
    required this.navItems,
    required this.onLogout,
    this.onNavTap,
    this.subtitleSpaced = false,
    this.extraFooter,
  });

  final String name;
  final String subtitle;
  final String? avatarUrl;
  final String badgeLabel;
  final Color badgeColor;
  final Color badgeTextColor;
  final bool showEditButton;
  final VoidCallback onEdit;
  final List<_StatItem> stats;
  final List<_MenuEntry> entries;
  final String footerLabel;
  final List<(IconData, String)> navItems;
  final VoidCallback onLogout;
  final ValueChanged<int>? onNavTap;
  final bool subtitleSpaced;
  final Widget? extraFooter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const flexes = [116, 110, 116];

    return Scaffold(
      backgroundColor: kProfileBg,
      body: PhoneFrame(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // ── Header biru (tinggi 265, sama dengan Figma) ──
              SizedBox(
                height: 265,
                width: double.infinity,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primary, AppColors.secondary],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    ),
                    // Ornamen lingkaran putus-putus + tanda tanya samar
                    const Positioned(
                      top: 3,
                      right: 2,
                      child: SizedBox(
                        width: 114,
                        height: 114,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: Size(114, 114),
                              painter: _DashedCirclePainter(
                                  color: Color(0x0FFFFFFF)),
                            ),
                            Icon(Icons.question_mark,
                                size: 64, color: Color(0x0FFFFFFF)),
                          ],
                        ),
                      ),
                    ),
                    // Avatar, nama, subjudul, lencana (di tengah)
                    Positioned(
                      top: 56,
                      left: 0,
                      right: 0,
                      child: Column(
                        children: [
                          ProfileAvatar(
                            size: 72,
                            name: name,
                            url: avatarUrl,
                            background: AppColors.primary,
                            foreground: AppColors.textWhite,
                            ringColor: const Color(0x40FFFFFF),
                            ringWidth: 4,
                            ringGap: 0,
                            badge: const CameraBadge(
                              background: AppColors.warning,
                              iconColor: AppColors.primary,
                              size: 24,
                              borderWidth: 1.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            name,
                            style: textTheme.titleLarge?.copyWith(
                              color: AppColors.textWhite,
                              fontSize: 18,
                              height: 24 / 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            style: textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF90CAF9),
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: FontWeight.w500,
                              letterSpacing: subtitleSpaced ? 1.5 : 0,
                            ),
                          ),
                          const SizedBox(height: 12.5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 3.8),
                            decoration: BoxDecoration(
                              color: badgeColor,
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Text(
                              badgeLabel,
                              style: TextStyle(
                                color: badgeTextColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (showEditButton)
                      Positioned(
                        top: 48,
                        right: 16,
                        child: InkWell(
                          onTap: onEdit,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Color(0x26FFFFFF),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.edit,
                                color: AppColors.textWhite, size: 18),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ── Kartu statistik (menimpa header 20px) ──
              Transform.translate(
                offset: const Offset(0, -20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ProfileCard(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      children: [
                        for (var i = 0; i < stats.length; i++) ...[
                          Expanded(
                            flex: flexes[i % 3],
                            child: _StatCell(item: stats[i]),
                          ),
                          if (i < stats.length - 1)
                            Container(
                              width: 1,
                              height: 40,
                              color: const Color(0xFFE8EAF7),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // ── Menu pengaturan ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: SectionLabel('Pengaturan'),
                    ),
                    const SizedBox(height: 8),
                    ProfileCard(
                      padding: EdgeInsets.zero,
                      child: _RoleMenuList(entries: entries),
                    ),
                    const SizedBox(height: 8),
                    _RoleLogoutTile(onTap: onLogout),
                    const SizedBox(height: 24),
                    Center(
                      child: Column(
                        children: [
                          if (extraFooter != null) ...[
                            extraFooter!,
                            const SizedBox(height: 12),
                          ],
                          Text(
                            footerLabel,
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              height: 15 / 11,
                              fontWeight: FontWeight.w500,
                              color: kProfileGray,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < 3; i++)
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 11),
                                  child: Text(
                                    '*',
                                    style: TextStyle(
                                      fontSize: 16,
                                      height: 1,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFB8BFE0),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ProfileBottomNav(
        items: navItems,
        currentIndex: 2,
        onTap: onNavTap,
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.item});
  final _StatItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              item.value,
              style: textTheme.titleLarge?.copyWith(
                fontSize: 22,
                height: 1.3,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            if (item.star) ...[
              const SizedBox(width: 4),
              const Icon(Icons.star_rounded,
                  color: AppColors.warning, size: 18),
            ],
          ],
        ),
        Text(
          item.label,
          style: textTheme.bodySmall?.copyWith(
            fontSize: 11,
            height: 1.4,
            color: kProfileGray,
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════
// Komponen menu
// ════════════════════════════════════════════════════════════

class _MenuEntry {
  const _MenuEntry(this.icon, this.label, this.onTap,
      {this.badge, this.tileWidth = 36});
  final double tileWidth;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int? badge;
}

/// Daftar menu Penjual/Kurir (baris 68, ikon bulat 36, garis pemisah tipis).
class _RoleMenuList extends StatelessWidget {
  const _RoleMenuList({required this.entries});
  final List<_MenuEntry> entries;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            InkWell(
              onTap: entries[i].onTap,
              child: SizedBox(
                height: 68,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(entries[i].icon,
                            size: 18, color: AppColors.textWhite),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entries[i].label,
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      if (entries[i].badge != null)
                        Container(
                          width: 22,
                          height: 22,
                          margin: const EdgeInsets.only(right: 6),
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${entries[i].badge}',
                            style: const TextStyle(
                              color: AppColors.textWhite,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const Icon(Icons.chevron_right,
                          color: kProfileGray, size: 22),
                    ],
                  ),
                ),
              ),
            ),
            if (i < entries.length - 1)
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: kProfileBg,
              ),
          ],
        ],
      ),
    );
  }
}

class _RoleLogoutTile extends StatelessWidget {
  const _RoleLogoutTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const red = AppColors.error;
    return ProfileCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 72,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFDE8E8),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.warning_rounded,
                        size: 19, color: red),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Keluar',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: red,
                          ),
                    ),
                  ),
                  Icon(Icons.chevron_right,
                      color: red.withValues(alpha: 0.6), size: 22),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menu Pembeli: 5 baris setinggi 72, tanpa garis pemisah.
class _BuyerMenuList extends StatelessWidget {
  const _BuyerMenuList({required this.entries});
  final List<_MenuEntry> entries;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          for (final e in entries)
            InkWell(
              onTap: e.onTap,
              child: SizedBox(
                height: 72,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
                  child: Row(
                    children: [
                      Container(
                        width: e.tileWidth,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child:
                            Icon(e.icon, size: 20, color: AppColors.primary),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          e.label,
                          style: textTheme.bodyLarge?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right,
                          color: Color(0xFF76767F), size: 22),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BuyerLogoutTile extends StatelessWidget {
  const _BuyerLogoutTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const red = AppColors.error;
    return Material(
      color: const Color(0xFFFAF7FB),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF4E2E5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: Row(
              children: [
                const Icon(Icons.logout_rounded, size: 20, color: red),
                const SizedBox(width: 17),
                Text(
                  'Keluar',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: red,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu kupon 140x80: ikon tiket, garis putus-putus, teks (sama seperti
/// Figma, termasuk teks yang terpotong di bagian bawah).
class _CouponCard extends StatelessWidget {
  const _CouponCard({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    final code = '#${number.toString().padLeft(3, '0')}';
    return SizedBox(
      width: 140,
      height: 80,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF1E2783), Color(0xFF3545A6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 54,
                    child: Center(
                      child: Icon(Icons.confirmation_number_rounded,
                          size: 22, color: AppColors.warning),
                    ),
                  ),
                  const Positioned(
                    left: 54,
                    top: 9,
                    bottom: 9,
                    width: 1,
                    child: CustomPaint(
                      painter: _DashedLinePainter(color: Color(0xFF6B8DD8)),
                    ),
                  ),
                  Positioned(
                    left: 63,
                    top: 0,
                    width: 70,
                    height: 80,
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minHeight: 0,
                      maxHeight: 200,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Kupon\n$code',
                            style: const TextStyle(
                              color: AppColors.textWhite,
                              fontSize: 12,
                              height: 0.86,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Undian\nBerhad\niah',
                            style: TextStyle(
                              color: Color(0xFF8CA2E6),
                              fontSize: 10,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3.7),
                            decoration: BoxDecoration(
                              color: AppColors.success,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Berlaku',
                              style: TextStyle(
                                color: AppColors.textWhite,
                                fontSize: 8,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned.fill(
            child: CustomPaint(
              painter: _DashedRRectPainter(
                color: Color(0xFF6C8FE8),
                radius: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 1.2;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(
            stroke / 2, stroke / 2, size.width - stroke, size.height - stroke),
        Radius.circular(radius),
      ));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        final end = d + 3 > m.length ? m.length : d + 3;
        canvas.drawPath(m.extractPath(d, end), paint);
        d += 5.5;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) => false;
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var y = 0.0;
    while (y < size.height) {
      final end = y + 3 > size.height ? size.height : y + 3;
      canvas.drawLine(Offset(0.5, y), Offset(0.5, end), paint);
      y += 6;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) => false;
}

/// Ornamen lingkaran putus-putus di header.
class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 8.0;
    const dashCount = 17;
    const gapRatio = 0.3;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    const twoPi = 3.141592653589793 * 2;
    const sweep = twoPi / dashCount;
    const dash = sweep * (1 - gapRatio);
    for (var i = 0; i < dashCount; i++) {
      canvas.drawArc(rect, i * sweep, dash, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) => false;
}