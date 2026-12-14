import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../models/buyer_tenant.dart';

class BuyerHomeScreen extends StatefulWidget {
  const BuyerHomeScreen({
    super.key,
    required this.name,
    this.email,
    required this.onSignOut,
    this.signOutError,
    required this.loadTenants,
    this.openTenant,
    this.openCart,
    this.openActivity,
    this.openAccount,
    this.openNotifications,
    this.cartCount = 0,
    this.initialShowPromos = false,
  });

  final String name;
  final String? email;
  final Future<void> Function() onSignOut;
  final String? signOutError;
  final Future<List<BuyerTenant>> Function() loadTenants;
  final ValueChanged<String>? openTenant;
  final VoidCallback? openCart, openActivity, openAccount, openNotifications;

  /// Jumlah item di keranjang, tampil sebagai badge di ikon keranjang.
  final int cartCount;

  /// True saat dibuka dari tab Promo di halaman lain (Aktivitas/Akun).
  final bool initialShowPromos;

  @override
  State<BuyerHomeScreen> createState() => _BuyerHomeScreenState();
}

class _BuyerHomeScreenState extends State<BuyerHomeScreen> {
  late Future<List<BuyerTenant>> _tenants;
  BuyerCategory _category = BuyerCategory.all;
  final _search = TextEditingController();
  String _query = '';
  bool _openOnly = false;
  late bool _showPromos = widget.initialShowPromos;

  static const _categoryIcons = {
    BuyerCategory.all: Icons.grid_view_rounded,
    BuyerCategory.rice: Icons.rice_bowl_rounded,
    BuyerCategory.noodles: Icons.ramen_dining_rounded,
    BuyerCategory.drinks: Icons.local_cafe_rounded,
    BuyerCategory.snacks: Icons.cookie_rounded,
  };

  @override
  void initState() {
    super.initState();
    _tenants = widget.loadTenants();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final next = widget.loadTenants();
    setState(() => _tenants = next);
    try {
      await next;
    } catch (_) {
      // FutureBuilder shows the error and lets the user retry.
    }
  }

  void _openSection(VoidCallback? action, String label) {
    if (action != null) {
      action();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label belum tersedia di versi ini.')),
    );
  }

  Future<void> _filter() async {
    final selected = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                'Filter warung',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (final option in [false, true])
              ListTile(
                title: Text(option ? 'Hanya warung yang buka' : 'Semua warung'),
                trailing: _openOnly == option
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    );
    if (mounted && selected != null) setState(() => _openOnly = selected);
  }

  void _account() {
    final openAccount = widget.openAccount;
    if (openAccount != null) {
      openAccount();
      return;
    }
    _showSheet(
      'Akun Pembeli',
      [
        Text(widget.name),
        if (widget.email case final email?) Text(email),
        if (widget.signOutError case final message?) Text(message),
      ],
      action: (sheetContext) => ElevatedButton(
        onPressed: () {
          Navigator.pop(sheetContext);
          widget.onSignOut();
        },
        child: const Text('Keluar'),
      ),
    );
  }

  void _tenantDetail(BuyerTenant tenant) {
    final openTenant = widget.openTenant;
    if (openTenant != null) {
      openTenant(tenant.id);
      return;
    }
    _showSheet(tenant.name, [
      if (tenant.address?.isNotEmpty == true) Text(tenant.address!),
      if (tenant.description?.isNotEmpty == true) Text(tenant.description!),
      const SizedBox(height: 12),
      const Text('Menu tersedia'),
      if (tenant.menus.isEmpty) const Text('Belum ada menu tersedia.'),
      for (final menu in tenant.menus) Text(menu.name),
    ]);
  }

  void _showSheet(
    String title,
    List<Widget> content, {
    Widget Function(BuildContext)? action,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .65,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              ...content,
              if (action != null) ...[
                const SizedBox(height: 20),
                action(context),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: _showPromos ? _promoPage(context) : _explore(context),
          ),
        ),
      ),
      bottomNavigationBar: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: BottomNavigationBar(
            currentIndex: _showPromos ? 2 : 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded),
                label: 'Jelajahi',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_rounded),
                label: 'Aktivitas',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.confirmation_number_outlined),
                label: 'Promo',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_rounded),
                label: 'Akun',
              ),
            ],
            onTap: (index) {
              switch (index) {
                case 0:
                  setState(() => _showPromos = false);
                case 1:
                  _openSection(widget.openActivity, 'Aktivitas');
                case 2:
                  setState(() => _showPromos = true);
                case 3:
                  _account();
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _explore(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        key: const PageStorageKey('buyer-explore'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: ColoredBox(
              color: AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, ${widget.name.split(RegExp(r'\s+')).first}! 👋',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.headlineMedium,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 15,
                                color: AppColors.secondary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Kampus ITS, Sukolilo',
                                  style: theme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Notifikasi',
                      onPressed: () =>
                          _openSection(widget.openNotifications, 'Notifikasi'),
                      icon: const Icon(Icons.notifications_none_rounded),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Keranjang',
                      onPressed: () =>
                          _openSection(widget.openCart, 'Keranjang'),
                      icon: Badge(
                        isLabelVisible: widget.cartCount > 0,
                        label: Text('${widget.cartCount}'),
                        child: const Icon(Icons.shopping_cart_rounded),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: ColoredBox(
              color: AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: TextField(
                  controller: _search,
                  onChanged: (query) =>
                      setState(() => _query = query.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    hintText: 'Cari makanan atau warung...',
                    prefixIcon: Icon(Icons.search_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(32)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(32)),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(32)),
                      borderSide: BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _sectionTitle(
              'Promo Hari Ini',
              TextButton(
                onPressed: () => setState(() => _showPromos = true),
                child: const Text('Lihat Semua'),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: LayoutBuilder(
              builder: (context, constraints) => SizedBox(
                height: 160,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _promos.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 16),
                  itemBuilder: (context, index) => SizedBox(
                    width: math.min(
                      math.max(constraints.maxWidth - 56, 0),
                      390,
                    ),
                    child: _promoCard(context, _promos[index]),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 26, bottom: 6),
              child: SizedBox(
                height: 90,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: BuyerCategory.values.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final category = BuyerCategory.values[index];
                    final selected = _category == category;
                    return Semantics(
                      button: true,
                      selected: selected,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(() => _category = category),
                        child: SizedBox(
                          width: 68,
                          child: Column(
                            children: [
                              Container(
                                width: 60,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.surface,
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  _categoryIcons[category],
                                  color: selected
                                      ? AppColors.textWhite
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    category.label,
                                    style: theme.bodySmall?.copyWith(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _sectionTitle(
              'Warung Sekitar Kampus',
              TextButton.icon(
                onPressed: _filter,
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(_openOnly ? 'Buka saja' : 'Filter'),
              ),
            ),
          ),
          FutureBuilder<List<BuyerTenant>>(
            future: _tenants,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                );
              }
              if (snapshot.hasError) {
                return SliverToBoxAdapter(
                  child: Center(
                    child: Column(
                      children: [
                        const Text('Daftar warung belum bisa dimuat.'),
                        TextButton(
                          onPressed: _refresh,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final tenants = snapshot.data!;
              final visible = tenants
                  .where(
                    (tenant) =>
                        tenant.matches(_query, _category, openOnly: _openOnly),
                  )
                  .toList();
              if (visible.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tenants.isEmpty
                          ? 'Belum ada warung yang terdaftar.'
                          : 'Tidak ada warung yang cocok.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
                sliver: SliverList.separated(
                  itemCount: visible.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 18),
                  itemBuilder: (context, index) => _TenantCard(
                    tenant: visible[index],
                    onTap: () => _tenantDetail(visible[index]),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String label, Widget action) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.titleLarge),
            ),
            action,
          ],
        ),
      );

  static const _promos = [
    ('Diskon 50%\nSetiap Senin', 'assets/buyer_home/promo-burger.jpg'),
    ('Gratis Ongkir\nArea Kampus', null),
  ];

  Widget _promoPage(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Promo Hari Ini',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 18),
          for (final promo in _promos) ...[
            SizedBox(height: 160, child: _promoCard(context, promo)),
            const SizedBox(height: 14),
          ],
        ],
      );

  Widget _promoCard(BuildContext context, (String, String?) promo) {
    final theme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('CONTOH PROMO',
                        style: theme.bodySmall
                            ?.copyWith(color: AppColors.lightBlue)),
                  ),
                  const SizedBox(height: 4),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(promo.$1,
                          style: theme.titleLarge
                              ?.copyWith(color: AppColors.textWhite)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.warning,
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      minimumSize: const Size(0, 32),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () =>
                        _showSheet(promo.$1.replaceAll('\n', ' '), const [
                      Text(
                        'Promo contoh untuk tampilan. Voucher belum aktif.',
                      ),
                    ]),
                    child: const FittedBox(
                        fit: BoxFit.scaleDown, child: Text('Lihat detail')),
                  ),
                ],
              ),
            ),
            if (promo.$2 case final image?) ...[
              const SizedBox(width: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  image,
                  width: 88,
                  height: 88,
                  fit: BoxFit.cover,
                ),
              ),
            ] else
              const Icon(
                Icons.delivery_dining_rounded,
                size: 68,
                color: AppColors.lightBlue,
              ),
          ],
        ),
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  const _TenantCard({required this.tenant, required this.onTap});

  final BuyerTenant tenant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final categories = tenant.menus
        .map((menu) => menu.category)
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .toSet();
    final description =
        categories.isEmpty ? tenant.description : categories.join(', ');
    final imageUrl = tenant.imageUrl?.trim();
    final placeholder = ColoredBox(
      color: AppColors.lightBlue,
      child: const Center(
        child: Icon(
          Icons.storefront_rounded,
          color: AppColors.secondary,
          size: 48,
        ),
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 2.1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imageUrl != null && imageUrl.isNotEmpty)
                    Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => placeholder,
                    )
                  else
                    placeholder,
                  Positioned(
                    top: 12,
                    left: 12,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tenant.isOpen
                            ? AppColors.success
                            : AppColors.textSecondary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Text(
                          tenant.isOpen ? 'BUKA' : 'TUTUP',
                          style: theme.bodySmall?.copyWith(
                            color: AppColors.textWhite,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(tenant.name, style: theme.titleMedium),
                      ),
                      if (tenant.rating case final rating?) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.warning,
                          size: 18,
                        ),
                        Text(
                          rating.toStringAsFixed(1),
                          style: theme.titleMedium,
                        ),
                      ],
                    ],
                  ),
                  if (description?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(description!, style: theme.bodySmall),
                  ],
                  if (tenant.address?.isNotEmpty == true) ...[
                    const Divider(height: 20),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(tenant.address!, style: theme.bodySmall),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
