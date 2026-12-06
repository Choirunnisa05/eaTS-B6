import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/courier_order.dart';

class CourierOrderService {
  final SupabaseClient _supabase;

  CourierOrderService({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  // Membaca pesanan yang belum memiliki kurir.
  // Belum berarti pesanan siap diambil kurir.
  Future<List<CourierOrder>> getUnassignedOrders() async {
    final response = await _supabase
        .from('orders')
        .select('''
          id,
          status,
          courier_id,
          delivery_address,
          delivery_fee,
          total_amount,
          created_at,
          tenants (
            name,
            address
          ),
          order_items (
            menu_name,
            quantity,
            unit_price,
            line_total
          )
        ''')
        .isFilter('courier_id', null)
        .order('created_at', ascending: false)
        .limit(20);

    return response.map((json) => CourierOrder.fromJson(json)).toList();
  }
}
