import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/order_status.dart';
import '../models/courier_order.dart';
import '../services/courier_order_service.dart';

enum CourierActivityStatus { ongoing, completed, skipped }

/// Satu baris aktivitas kurir, dibentuk dari CourierOrder (tabel orders).
class CourierActivity {
  final CourierOrder order;
  final String id;
  final String buyerName;
  final String restaurantName;
  final String destination;
  final String time;
  final int deliveryFee;
  final CourierActivityStatus status;
  final bool isPickedUp;

  const CourierActivity({
    required this.order,
    required this.id,
    required this.buyerName,
    required this.restaurantName,
    required this.destination,
    required this.time,
    required this.deliveryFee,
    required this.status,
    this.isPickedUp = false,
  });

  factory CourierActivity.fromOrder(CourierOrder order) {
    final created = order.createdAt;
    String two(int v) => v.toString().padLeft(2, '0');
    return CourierActivity(
      order: order,
      id: order.code,
      buyerName: order.buyerName,
      restaurantName: order.tenantName,
      destination: order.deliveryAddress,
      time: created == null
          ? '-'
          : '${two(created.day)}/${two(created.month)} '
              '${two(created.hour)}:${two(created.minute)} WIB',
      deliveryFee: order.deliveryFee,
      // Tab ketiga berisi pesanan yang dibatalkan setelah diambil kurir.
      status: order.isOngoing
          ? CourierActivityStatus.ongoing
          : order.status == OrderStatusValue.delivered
              ? CourierActivityStatus.completed
              : CourierActivityStatus.skipped,
      isPickedUp: order.isPickedUp,
    );
  }
}

class CourierActivityScreen extends StatefulWidget {
  const CourierActivityScreen({super.key, this.service, this.onContinue});

  final CourierOrderService? service;

  /// Melanjutkan pengantaran yang sedang berjalan (alur di CourierHomeScreen).
  final Future<void> Function(CourierOrder order)? onContinue;

  @override
  State<CourierActivityScreen> createState() => CourierActivityScreenState();
}

class CourierActivityScreenState extends State<CourierActivityScreen> {
  late final CourierOrderService _service =
      widget.service ?? CourierOrderService();
  CourierActivityStatus _selectedTab = CourierActivityStatus.ongoing;
  List<CourierActivity> _activities = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    reload();
  }

  /// Dipanggil saat tab Aktivitas dibuka dan setelah pengantaran selesai.
  Future<void> reload() async {
    setState(() {
      _loading = _activities.isEmpty;
      _error = null;
    });
    try {
      final orders = await _service.getMyOrders();
      if (!mounted) return;
      setState(() {
        _activities = orders.map(CourierActivity.fromOrder).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat aktivitas.';
      });
    }
  }

  Future<void> _continue(CourierActivity activity) async {
    final onContinue = widget.onContinue;
    if (onContinue == null) return;
    await onContinue(activity.order);
    if (mounted) reload();
  }

  String _rupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    return 'Rp $formatted';
  }

  List<CourierActivity> get _filteredActivities {
    return _activities
        .where((activity) => activity.status == _selectedTab)
        .toList();
  }

  int get _completedEarnings {
    return _activities
        .where((activity) => activity.status == CourierActivityStatus.completed)
        .fold(0, (total, activity) => total + activity.deliveryFee);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final activities = _filteredActivities;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Aktivitas'),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // TAB FILTER AKTIVITAS
            Container(
              color: AppColors.surface,
              child: Row(
                children: [
                  _tab('Sedang Berjalan', CourierActivityStatus.ongoing),
                  _tab('Selesai', CourierActivityStatus.completed),
                  _tab('Dibatalkan', CourierActivityStatus.skipped),
                ],
              ),
            ),

            // KONTEN AKTIVITAS
            Expanded(
              child: RefreshIndicator(
                onRefresh: reload,
                child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  // RINGKASAN AKTIVITAS
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${_activities.length}',
                                style: textTheme.titleLarge?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text('Total Tugas', style: textTheme.bodySmall),
                            ],
                          ),
                        ),
                        Container(
                          height: 45,
                          width: 1,
                          color: AppColors.border,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                _rupiah(_completedEarnings),
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Total Penghasilan',
                                textAlign: TextAlign.center,
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  const SizedBox(height: 16),

                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null)
                    Center(child: Text(_error!, style: textTheme.bodySmall))
                  else if (activities.isEmpty)
                    _emptyState()
                  else
                    ...activities.map(_activityCard),
                ],
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, CourierActivityStatus status) {
    final selected = _selectedTab == status;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedTab = status;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? AppColors.primary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? AppColors.primary : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }

  Widget _activityCard(CourierActivity activity) {
    final textTheme = Theme.of(context).textTheme;

    String statusLabel;
    Color statusColor;

    switch (activity.status) {
      case CourierActivityStatus.ongoing:
        statusLabel = 'Sedang Berjalan';
        statusColor = AppColors.primary;
        break;
      case CourierActivityStatus.completed:
        statusLabel = 'Selesai';
        statusColor = AppColors.success;
        break;
      case CourierActivityStatus.skipped:
        statusLabel = 'Dibatalkan';
        statusColor = AppColors.error;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER ORDER
          Row(
            children: [
              Expanded(
                child: Text(
                  activity.id,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // INFORMASI PEMBELI
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(activity.buyerName, style: textTheme.bodySmall),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // RESTORAN DAN TUJUAN
          Row(
            children: [
              const Icon(
                Icons.storefront_outlined,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  activity.restaurantName,
                  style: textTheme.bodyMedium,
                ),
              ),
              const Icon(
                Icons.arrow_forward,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  activity.destination,
                  style: textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (activity.status == CourierActivityStatus.ongoing) ...[
            // PROGRESS PENGANTARAN
            Row(
              children: [
                _progressStep('Diterima', completed: true, active: false),
                Expanded(child: Container(height: 3, color: AppColors.primary)),
                _progressStep(
                  'Diambil',
                  completed: activity.isPickedUp,
                  active: !activity.isPickedUp,
                ),
                Expanded(
                  child: Container(
                    height: 3,
                    color: activity.isPickedUp
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
                _progressStep('Diantar', completed: false, active: false),
              ],
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: widget.onContinue == null
                    ? null
                    : () => _continue(activity),
                child: Text(
                  activity.isPickedUp
                      ? 'Lanjut ke Pemesan'
                      : 'Ambil Pesanan di Warung',
                ),
              ),
            ),
          ] else ...[
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(activity.time, style: textTheme.bodySmall),
                ),
                Text(
                  activity.status == CourierActivityStatus.skipped
                      ? '-'
                      : _rupiah(activity.deliveryFee),
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _progressStep(
    String label, {
    required bool completed,
    required bool active,
  }) {
    final color = completed
        ? AppColors.primary
        : active
        ? AppColors.primary
        : AppColors.border;

    return Column(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: completed || active ? AppColors.primary : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
          child: completed
              ? const Icon(Icons.check, color: Colors.white, size: 16)
              : active
              ? const Icon(Icons.circle, size: 9, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 55),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(Icons.inbox_outlined, size: 48, color: AppColors.textSecondary),
          SizedBox(height: 12),
          Text(
            'Belum ada aktivitas pada kategori ini.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
