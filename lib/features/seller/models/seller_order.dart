import '../../../core/utils/order_status.dart';
/// Status pesanan.
///
/// [dbValue] adalah teks yang disimpan di kolom `orders.status`. Nilainya
/// HARUS sama dengan daftar yang diizinkan aturan CHECK `orders_status_check`
/// di database: pending, confirmed, preparing, on_delivery, delivered,
/// cancelled. [label] adalah teks yang tampil di aplikasi.
enum OrderStatus {
  masuk('pending', 'Baru Masuk'),
  diterima('confirmed', 'Diterima'),
  diproses('preparing', 'Diproses'),
  diantar('on_delivery', 'Diantar Kurir'),
  selesai('delivered', 'Selesai'),
  dibatalkan('cancelled', 'Dibatalkan');

  const OrderStatus(this.dbValue, this.label);

  final String dbValue;

  /// Teks yang tampil di label status pada kartu pesanan.
  final String label;

  /// Membaca teks dari kolom `orders.status`. Huruf besar/kecil diabaikan.
  /// Teks status lama berbahasa Indonesia ikut dikenali untuk berjaga-jaga.
  static OrderStatus fromDb(String? value) {
    final v = (value ?? '').trim().toLowerCase();
    for (final status in OrderStatus.values) {
      if (status.dbValue == v) return status;
    }
    return switch (v) {
      'pesanan masuk' || 'baru' => OrderStatus.masuk,
      'diterima' => OrderStatus.diterima,
      'diproses penjual' || 'diproses' => OrderStatus.diproses,
      'dijemput kurir' || 'tiba di titik' => OrderStatus.diantar,
      'selesai' || 'completed' => OrderStatus.selesai,
      'dibatalkan' || 'canceled' => OrderStatus.dibatalkan,
      _ => OrderStatus.masuk,
    };
  }
}

/// Tab di halaman Pesanan penjual beserta status yang masuk ke tab itu.
///
/// Database tidak punya status "siap dijemput", jadi tab ketiga berisi
/// pesanan yang sedang diantar kurir (on_delivery).
enum SellerOrderTab {
  masuk('Masuk', [OrderStatus.masuk]),
  diproses('Diproses', [OrderStatus.diterima, OrderStatus.diproses]),
  diantar('Diantar', [OrderStatus.diantar]),
  selesai('Selesai', [OrderStatus.selesai]),
  batal('Batal', [OrderStatus.dibatalkan]);

  const SellerOrderTab(this.label, this.statuses);

  final String label;
  final List<OrderStatus> statuses;
}

/// Satu baris menu di dalam pesanan (tabel `order_items`).
class SellerOrderItem {
  final String id;
  final String? menuId;
  final String menuName;
  final int unitPrice;
  final int quantity;

  const SellerOrderItem({
    required this.id,
    required this.menuName,
    required this.unitPrice,
    required this.quantity,
    this.menuId,
  });

  int get lineTotal => unitPrice * quantity;

  factory SellerOrderItem.fromMap(Map<String, dynamic> map) {
    return SellerOrderItem(
      id: map['id'] as String,
      menuId: map['menu_id'] as String?,
      menuName: map['menu_name'] as String? ?? '',
      unitPrice: ((map['unit_price'] as num?) ?? 0).round(),
      quantity: ((map['quantity'] as num?) ?? 0).toInt(),
    );
  }
}

/// Pesanan yang masuk ke warung (tabel `orders`).
class SellerOrder {
  final String id;
  final String buyerId;

  /// Diambil dari tabel `profiles` (kolom full_name) lewat relasi buyer_id.
  final String buyerName;
  final String tenantId;
  final String? courierId;

  /// Kosong berarti self-pickup.
  final String? deliveryAddress;
  final String? deliveryNotes;
  final String paymentMethod;
  final OrderStatus status;
  final int subtotal;
  final int deliveryFee;
  final int totalAmount;
  final DateTime createdAt;
  final List<SellerOrderItem> items;

  const SellerOrder({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.tenantId,
    required this.status,
    required this.totalAmount,
    required this.createdAt,
    required this.items,
    this.courierId,
    this.deliveryAddress,
    this.deliveryNotes,
    this.paymentMethod = 'COD',
    this.subtotal = 0,
    this.deliveryFee = 0,
  });

  bool get isDelivery => (deliveryAddress ?? '').trim().isNotEmpty;

  /// Nomor pesanan yang ditampilkan, contoh "#ORD-001".
  /// Tabel `orders` belum punya kolom nomor pesanan, jadi dibuat dari id.
  /// Format sama dengan pembeli & kurir (core/utils/order_status.dart).
  String get displayCode => '#${orderCodeOf(id)}';

  factory SellerOrder.fromMap(Map<String, dynamic> map) {
    final profile = map['profiles'];
    final rawItems = map['order_items'] as List<dynamic>? ?? const [];
    return SellerOrder(
      id: map['id'] as String,
      buyerId: map['buyer_id'] as String? ?? '',
      buyerName: profile is Map<String, dynamic>
          ? (profile['full_name'] as String? ?? 'Pembeli')
          : 'Pembeli',
      tenantId: map['tenant_id'] as String? ?? '',
      courierId: map['courier_id'] as String?,
      deliveryAddress: map['delivery_address'] as String?,
      deliveryNotes: map['delivery_notes'] as String?,
      paymentMethod: map['payment_method'] as String? ?? 'COD',
      status: OrderStatus.fromDb(map['status'] as String?),
      subtotal: ((map['subtotal'] as num?) ?? 0).round(),
      deliveryFee: ((map['delivery_fee'] as num?) ?? 0).round(),
      totalAmount: ((map['total_amount'] as num?) ?? 0).round(),
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      items: rawItems
          .map((e) => SellerOrderItem.fromMap(e as Map<String, dynamic>))
          .toList(),
    );
  }

  SellerOrder copyWith({OrderStatus? status}) {
    return SellerOrder(
      id: id,
      buyerId: buyerId,
      buyerName: buyerName,
      tenantId: tenantId,
      courierId: courierId,
      deliveryAddress: deliveryAddress,
      deliveryNotes: deliveryNotes,
      paymentMethod: paymentMethod,
      status: status ?? this.status,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      totalAmount: totalAmount,
      createdAt: createdAt,
      items: items,
    );
  }
}
