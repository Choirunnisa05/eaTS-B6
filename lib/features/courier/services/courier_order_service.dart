import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/order_status.dart';
import '../models/courier_accept_result.dart';
import '../models/courier_order.dart';

/// Query pesanan untuk peran KURIR.
///
/// Alur status (lihat core/utils/order_status.dart):
///   penjual menerima pesanan  -> status preparing, courier_id kosong
///   kurir menerima tawaran    -> courier_id diisi id kurir
///   kurir mengambil makanan   -> status on_delivery
///   kurir menyerahkan pesanan -> status delivered
class CourierOrderService {
  final SupabaseClient _supabase;

  CourierOrderService({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  static const _columns = '''
    id,
    status,
    courier_id,
    buyer_id,
    delivery_address,
    delivery_notes,
    delivery_latitude,
    delivery_longitude,
    delivery_fee,
    total_amount,
    created_at,
    tenants (
      name,
      address,
      latitude,
      longitude
    ),
    order_items (
      menu_name,
      quantity,
      unit_price,
      line_total
    )
  ''';

  /// Nama & telepon pembeli dari profiles. Butuh policy baca profil lawan
  /// transaksi (lihat supabase_integrasi.sql). Kalau belum ada, query
  /// diulang tanpa data pembeli.
  static const _columnsWithBuyer =
      '$_columns, buyer:profiles!buyer_id(full_name, phone)';

  /// Status pesanan yang sudah diterima penjual dan boleh diambil kurir.
  static const _readyStatuses = [
    OrderStatusValue.confirmed,
    OrderStatusValue.preparing,
  ];

  String get _courierId {
    final user = _supabase.auth.currentUser;
    if (user == null) throw AuthException('Kurir belum login.');
    return user.id;
  }

  Future<List<CourierOrder>> _fetch(
    Future<List<Map<String, dynamic>>> Function(String columns) run,
  ) async {
    List<Map<String, dynamic>> rows;
    try {
      rows = await run(_columnsWithBuyer);
    } on PostgrestException {
      rows = await run(_columns);
    }
    return rows.map(CourierOrder.fromJson).toList();
  }

  /// Penawaran: pesanan yang sudah diterima penjual dan belum punya kurir.
  Future<List<CourierOrder>> getAvailableOrders() {
    return _fetch(
      (columns) => _supabase
          .from('orders')
          .select(columns)
          .isFilter('courier_id', null)
          .inFilter('status', _readyStatuses)
          .order('created_at', ascending: true)
          .limit(20),
    );
  }

  /// Semua pesanan yang pernah/sedang diantar kurir ini (Aktivitas & statistik).
  Future<List<CourierOrder>> getMyOrders() {
    final courierId = _courierId;
    return _fetch(
      (columns) => _supabase
          .from('orders')
          .select(columns)
          .eq('courier_id', courierId)
          .order('created_at', ascending: false)
          .limit(50),
    );
  }

  /// Menerima tawaran. Filter `courier_id is null` mencegah dua kurir
  /// mengambil pesanan yang sama: kalau sudah diambil, tidak ada baris berubah.
  Future<CourierAcceptResult> acceptOrder(String orderId) async {
    try {
      final rows = await _supabase
          .from('orders')
          .update({'courier_id': _courierId})
          .eq('id', orderId)
          .isFilter('courier_id', null)
          .inFilter('status', _readyStatuses)
          .select('id');
      return rows.isNotEmpty
          ? CourierAcceptResult.success()
          : CourierAcceptResult.alreadyTaken();
    } on AuthException {
      return CourierAcceptResult.unauthorized();
    } on PostgrestException catch (e) {
      return e.code == '42501'
          ? CourierAcceptResult.unauthorized()
          : CourierAcceptResult.failed();
    }
  }

  /// Makanan sudah diambil dari warung.
  Future<void> markPickedUp(String orderId) =>
      _updateStatus(orderId, OrderStatusValue.onDelivery);

  /// Pesanan sudah diserahkan ke pembeli.
  Future<void> markDelivered(String orderId) =>
      _updateStatus(orderId, OrderStatusValue.delivered);

  Future<void> _updateStatus(String orderId, String status) async {
    final rows = await _supabase
        .from('orders')
        .update({'status': status})
        .eq('id', orderId)
        .eq('courier_id', _courierId)
        .select('id');
    if (rows.isEmpty) {
      throw Exception(
        'Status pesanan tidak berubah. Pesanan mungkin dibatalkan atau '
        'bukan milikmu.',
      );
    }
  }
}
