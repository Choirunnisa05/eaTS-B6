import '../../../core/utils/order_status.dart';

class CourierOrder {
  final String id;
  final String status;
  final String tenantName;
  final String pickupAddress;
  final String deliveryAddress;
  final String? deliveryNotes;
  final int deliveryFee;
  final int totalAmount;
  final List<CourierOrderItem> items;
  final String? courierId;
  final String buyerName;
  final String? buyerPhone;
  final DateTime? createdAt;

  const CourierOrder({
    required this.id,
    required this.status,
    required this.tenantName,
    required this.pickupAddress,
    required this.deliveryAddress,
    required this.deliveryFee,
    required this.totalAmount,
    required this.items,
    this.deliveryNotes,
    this.courierId,
    this.buyerName = 'Pembeli',
    this.buyerPhone,
    this.createdAt,
  });

  /// Kode pendek yang sama dengan tampilan pembeli & penjual (ORD-XXXXXX).
  String get code => orderCodeOf(id);

  /// Sudah diambil dari warung dan sedang diantar.
  bool get isPickedUp => status == OrderStatusValue.onDelivery;

  /// Masih dikerjakan kurir (belum selesai / batal).
  bool get isOngoing =>
      status == OrderStatusValue.confirmed ||
      status == OrderStatusValue.preparing ||
      status == OrderStatusValue.onDelivery;

  factory CourierOrder.fromJson(Map<String, dynamic> json) {
    final tenant = json['tenants'] as Map<String, dynamic>?;
    final buyer = json['buyer'] as Map<String, dynamic>?;
    final rawItems = json['order_items'] as List<dynamic>? ?? [];

    return CourierOrder(
      id: json['id'].toString(),
      status: json['status']?.toString() ?? OrderStatusValue.pending,
      tenantName: tenant?['name']?.toString() ?? 'Restoran',
      pickupAddress: tenant?['address']?.toString() ?? '-',
      deliveryAddress: json['delivery_address']?.toString() ?? '-',
      deliveryNotes: json['delivery_notes']?.toString(),
      deliveryFee: (json['delivery_fee'] as num?)?.toInt() ?? 0,
      totalAmount: (json['total_amount'] as num?)?.toInt() ?? 0,
      courierId: json['courier_id']?.toString(),
      buyerName: buyer?['full_name']?.toString() ?? 'Pembeli',
      buyerPhone: buyer?['phone']?.toString(),
      createdAt: DateTime.tryParse('${json['created_at']}')?.toLocal(),
      items: rawItems
          .map(
            (item) => CourierOrderItem.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class CourierOrderItem {
  final String menuName;
  final int quantity;
  final int unitPrice;
  final int lineTotal;

  const CourierOrderItem({
    required this.menuName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  factory CourierOrderItem.fromJson(Map<String, dynamic> json) {
    return CourierOrderItem(
      menuName: json['menu_name']?.toString() ?? 'Menu',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (json['unit_price'] as num?)?.toInt() ?? 0,
      lineTotal: (json['line_total'] as num?)?.toInt() ?? 0,
    );
  }
}
