import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/order_status.dart';
import 'supabase_service.dart';

/// Query pesanan untuk sisi PEMBELI (Status Pesanan, Aktivitas, Ulasan).
///
/// Pesanan dibuat lewat RPC `create_order_with_items` di layar checkout,
/// jadi service ini tidak membuat pesanan sendiri. Penjual memakai
/// SupabaseSellerRepository dan kurir memakai CourierOrderService.
class OrderService {
  /// ID pengguna yang sedang login. Melempar error jika belum login.
  String get _userId {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Pengguna belum login.');
    }
    return user.id;
  }

  static const _baseSelect = '*, tenants(name, address), order_items(*)';
  static const _courierSelect =
      '$_baseSelect, courier:profiles!courier_id(full_name, vehicle_plate, phone)';

  /// Mencoba query dengan data kurir. Kalau relasi/izin profiles belum ada,
  /// ulangi tanpa data kurir supaya halaman tetap tampil.
  Future<List<Map<String, dynamic>>> _select(
    Future<List<Map<String, dynamic>>> Function(String columns) run,
  ) async {
    try {
      return await run(_courierSelect);
    } on PostgrestException {
      return await run(_baseSelect);
    }
  }

  /// READ: daftar pesanan milik pembeli yang login (Aktivitas dan Riwayat).
  Future<List<BuyerOrder>> getMyOrders() async {
    final uid = _userId;
    final rows = await _select(
      (columns) => supabase
          .from(Tables.orders)
          .select(columns)
          .eq('buyer_id', uid)
          .order('created_at', ascending: false)
          .limit(50),
    );
    return rows.map(BuyerOrder.fromMap).toList();
  }

  /// READ: satu pesanan lengkap (Status Pesanan).
  Future<BuyerOrder?> getOrderById(String orderId) async {
    final rows = await _select(
      (columns) =>
          supabase.from(Tables.orders).select(columns).eq('id', orderId).limit(1),
    );
    return rows.isEmpty ? null : BuyerOrder.fromMap(rows.first);
  }

  /// READ: pesanan terbaru milik pembeli (dipakai setelah checkout berhasil).
  Future<BuyerOrder?> getLatestOrder() async {
    final uid = _userId;
    final rows = await _select(
      (columns) => supabase
          .from(Tables.orders)
          .select(columns)
          .eq('buyer_id', uid)
          .order('created_at', ascending: false)
          .limit(1),
    );
    return rows.isEmpty ? null : BuyerOrder.fromMap(rows.first);
  }

  /// UPDATE: pembeli membatalkan pesanan. Hanya boleh saat masih `pending`
  /// (belum diterima penjual). Mengembalikan false kalau status sudah berubah.
  Future<bool> cancelOrder(String orderId) async {
    final rows = await supabase
        .from(Tables.orders)
        .update({'status': OrderStatusValue.cancelled})
        .eq('id', orderId)
        .eq('buyer_id', _userId)
        .eq('status', OrderStatusValue.pending)
        .select('id');
    return rows.isNotEmpty;
  }

  /// UPDATE: pembeli mengonfirmasi pesanan sudah diterima.
  /// Kurir juga bisa menandai `delivered`, jadi kalau status sudah
  /// `delivered` dianggap berhasil.
  Future<void> confirmReceived(String orderId) async {
    await supabase
        .from(Tables.orders)
        .update({'status': OrderStatusValue.delivered})
        .eq('id', orderId)
        .eq('buyer_id', _userId)
        .eq('status', OrderStatusValue.onDelivery);
  }
}

/// Satu baris pesanan untuk tampilan pembeli.
class BuyerOrder {
  const BuyerOrder({
    required this.id,
    required this.tenantId,
    required this.tenantName,
    required this.status,
    required this.createdAt,
    required this.subtotal,
    required this.deliveryFee,
    required this.totalAmount,
    required this.items,
    this.tenantAddress,
    this.deliveryAddress,
    this.deliveryNotes,
    this.courierId,
    this.courierName,
    this.courierPlate,
    this.courierPhone,
    this.estimateMinutes,
  });

  final String id;
  final String tenantId;
  final String tenantName;
  final String? tenantAddress;
  final String status;
  final DateTime createdAt;
  final String? deliveryAddress;
  final String? deliveryNotes;
  final num subtotal;
  final num deliveryFee;
  final num totalAmount;
  final List<BuyerOrderItem> items;
  final String? courierId;
  final String? courierName;
  final String? courierPlate;
  final String? courierPhone;
  final int? estimateMinutes;

  String get code => orderCodeOf(id);
  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);
  String get itemsText =>
      items.map((i) => '${i.quantity}× ${i.name}').join(', ');

  factory BuyerOrder.fromMap(Map<String, dynamic> map) {
    final tenant = map['tenants'] as Map<String, dynamic>?;
    final courier = map['courier'] as Map<String, dynamic>?;
    final items = (map['order_items'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(BuyerOrderItem.fromMap)
        .toList();
    final subtotal = map['subtotal'] as num? ??
        items.fold<num>(0, (sum, i) => sum + i.lineTotal);
    final fee = map['delivery_fee'] as num? ?? 0;
    return BuyerOrder(
      id: map['id'] as String,
      tenantId: map['tenant_id'] as String? ?? '',
      tenantName: tenant?['name'] as String? ?? 'Warung',
      tenantAddress: tenant?['address'] as String?,
      status: map['status'] as String? ?? OrderStatusValue.pending,
      createdAt:
          DateTime.tryParse('${map['created_at']}')?.toLocal() ?? DateTime.now(),
      deliveryAddress: map['delivery_address'] as String?,
      deliveryNotes: map['delivery_notes'] as String?,
      subtotal: subtotal,
      deliveryFee: fee,
      totalAmount: map['total_amount'] as num? ?? subtotal + fee,
      items: items,
      courierId: map['courier_id'] as String?,
      courierName: courier?['full_name'] as String?,
      courierPlate: courier?['vehicle_plate'] as String?,
      courierPhone: courier?['phone'] as String?,
      // Kolom estimasi (menit) bisa bernama berbeda, ambil yang terisi.
      estimateMinutes: (map['estimated_total_time'] as num?)?.toInt() ??
          (map['delivery_estimate'] as num?)?.toInt(),
    );
  }
}

class BuyerOrderItem {
  const BuyerOrderItem({
    required this.menuId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  final String? menuId;
  final String name;
  final int quantity;
  final num unitPrice;
  final num lineTotal;

  factory BuyerOrderItem.fromMap(Map<String, dynamic> map) {
    final qty = (map['quantity'] as num?)?.toInt() ?? 0;
    final price = map['unit_price'] as num? ?? 0;
    return BuyerOrderItem(
      menuId: map['menu_id'] as String?,
      name: map['menu_name'] as String? ?? 'Menu',
      quantity: qty,
      unitPrice: price,
      lineTotal: map['line_total'] as num? ?? price * qty,
    );
  }
}
