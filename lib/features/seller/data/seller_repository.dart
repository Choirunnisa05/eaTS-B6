import 'dart:typed_data';

import '../models/seller_menu.dart';
import '../models/seller_order.dart';
import '../models/seller_tenant.dart';

/// Semua data yang dibutuhkan halaman penjual.
///
/// Screen dan Provider hanya mengenal kelas abstrak ini, tidak peduli datanya
/// dari mana. Untuk sekarang dipakai [DummySellerRepository] (data contoh).
/// Nanti tinggal dibuat `SupabaseSellerRepository` yang memanggil service
/// milik tim (branch feature/supabase-query-skeleton), lalu diganti di
/// main.dart. Screen tidak perlu diubah sama sekali.
abstract class SellerRepository {
  /// Warung milik penjual yang login.
  /// Supabase: TenantService (tenants where owner_id = user.id)
  /// + ReviewService.getReviewsByTenant() untuk rating.
  Future<SellerTenant?> fetchMyTenant();

  /// Supabase: TenantService.updateStatusBuka(tenantId, isOpen)
  Future<void> setTenantOpen(String tenantId, bool isOpen);

  /// Mengubah nama, deskripsi, alamat, telepon, dan foto warung.
  Future<SellerTenant> updateTenant(SellerTenant tenant);

  /// Mengunggah foto (menu/warung) dan mengembalikan URL publiknya.
  Future<String> uploadImage(Uint8List bytes, {required String fileName});

  /// Supabase: MenuService.getMenusByTenant(tenantId)
  Future<List<SellerMenu>> fetchMenus(String tenantId);

  /// Supabase: MenuService.addMenu(...)
  Future<SellerMenu> createMenu(SellerMenu menu);

  /// Supabase: MenuService.updateMenu(menu.id, menu.toMap())
  Future<SellerMenu> updateMenu(SellerMenu menu);

  /// Supabase: MenuService.deleteMenu(menuId)
  Future<void> deleteMenu(String menuId);

  /// Supabase: OrderService.getOrdersByTenant(tenantId)
  /// (tambahkan `profiles!buyer_id(full_name)` di select untuk nama pembeli)
  Future<List<SellerOrder>> fetchOrders(String tenantId);

  /// Supabase: OrderService.updateStatus(orderId, status.dbValue)
  Future<void> updateOrderStatus(String orderId, OrderStatus status);
}

/// Data contoh untuk membangun dan menguji tampilan sebelum tersambung ke
/// Supabase. Data disimpan di memori, jadi kembali seperti semula saat
/// aplikasi di-restart.
class DummySellerRepository implements SellerRepository {
  DummySellerRepository({this.delay = const Duration(milliseconds: 400)});

  /// Jeda buatan supaya loading state di UI ikut teruji.
  final Duration delay;

  int _idCounter = 100;

  SellerTenant _tenant = const SellerTenant(
    id: 'tenant-1',
    ownerId: 'user-seller-1',
    name: 'Warung Bu Kris',
    description: 'Masakan rumahan khas Jawa Timur',
    address: 'Kantin Pusat, ITS Sukolilo',
    phone: '081234567890',
    isOpen: true,
    rating: 4.8,
    reviewCount: 127,
  );

  final List<SellerMenu> _menus = [
    const SellerMenu(
      id: 'menu-1',
      tenantId: 'tenant-1',
      name: 'Nasi Goreng Spesial',
      description: 'Nasi goreng dengan telur, ayam suwir, dan kerupuk.',
      category: 'Nasi',
      price: 15000,
      stock: 20,
    ),
    const SellerMenu(
      id: 'menu-2',
      tenantId: 'tenant-1',
      name: 'Es Teh Manis',
      description: 'Teh melati dengan gula asli.',
      category: 'Minuman',
      price: 3000,
      stock: 50,
    ),
    const SellerMenu(
      id: 'menu-3',
      tenantId: 'tenant-1',
      name: 'Es Jeruk',
      description: 'Jeruk peras segar.',
      category: 'Minuman',
      price: 5000,
      stock: 40,
    ),
    const SellerMenu(
      id: 'menu-4',
      tenantId: 'tenant-1',
      name: 'Nasi Ayam Geprek',
      description: 'Nasi hangat dengan topping ayam geprek renyah, sambal '
          'bawang pedas level 3, telur ceplok, dan lalapan segar.',
      category: 'Nasi',
      price: 18000,
      stock: 45,
    ),
    const SellerMenu(
      id: 'menu-5',
      tenantId: 'tenant-1',
      name: 'Mie Ayam',
      description: 'Mie kuning dengan ayam kecap dan pangsit.',
      category: 'Mie',
      price: 12000,
      stock: 15,
    ),
  ];

  late final List<SellerOrder> _orders = _buildDummyOrders();

  List<SellerOrder> _buildDummyOrders() {
    final today = DateTime.now();
    DateTime jam(int h, int m) => DateTime(today.year, today.month, today.day, h, m);

    return [
      SellerOrder(
        id: '001',
        buyerId: 'buyer-1',
        buyerName: 'Andi Pratama',
        tenantId: 'tenant-1',
        deliveryAddress: 'Lobby Gedung Tower 2',
        status: OrderStatus.masuk,
        subtotal: 39000,
        deliveryFee: 3000,
        totalAmount: 42000,
        createdAt: jam(8, 32),
        items: const [
          SellerOrderItem(id: 'i1', menuId: 'menu-1', menuName: 'Nasi Goreng Spesial', unitPrice: 15000, quantity: 2),
          SellerOrderItem(id: 'i2', menuId: 'menu-2', menuName: 'Es Teh Manis', unitPrice: 3000, quantity: 1),
          SellerOrderItem(id: 'i3', menuName: 'Kerupuk', unitPrice: 2000, quantity: 3),
        ],
      ),
      SellerOrder(
        id: '002',
        buyerId: 'buyer-2',
        buyerName: 'Budi Santoso',
        tenantId: 'tenant-1',
        status: OrderStatus.masuk,
        subtotal: 28000,
        totalAmount: 28000,
        createdAt: jam(8, 45),
        items: const [
          SellerOrderItem(id: 'i4', menuId: 'menu-5', menuName: 'Mie Ayam', unitPrice: 12000, quantity: 1),
          SellerOrderItem(id: 'i5', menuName: 'Jus Jeruk', unitPrice: 8000, quantity: 2),
        ],
      ),
      SellerOrder(
        id: '003',
        buyerId: 'buyer-3',
        buyerName: 'Siti Rahma',
        tenantId: 'tenant-1',
        deliveryAddress: 'Kantin Departemen Sistem Informasi',
        status: OrderStatus.masuk,
        subtotal: 18000,
        deliveryFee: 5000,
        totalAmount: 23000,
        createdAt: jam(8, 59),
        items: const [
          SellerOrderItem(id: 'i6', menuId: 'menu-4', menuName: 'Nasi Ayam Geprek', unitPrice: 18000, quantity: 1),
        ],
      ),
      SellerOrder(
        id: '004',
        buyerId: 'buyer-4',
        buyerName: 'Dewi Lestari',
        tenantId: 'tenant-1',
        status: OrderStatus.diproses,
        subtotal: 20000,
        totalAmount: 20000,
        createdAt: jam(8, 10),
        items: const [
          SellerOrderItem(id: 'i7', menuId: 'menu-3', menuName: 'Es Jeruk', unitPrice: 5000, quantity: 4),
        ],
      ),
      SellerOrder(
        id: '005',
        buyerId: 'buyer-5',
        buyerName: 'Rizky Maulana',
        tenantId: 'tenant-1',
        deliveryAddress: 'Perpustakaan Pusat',
        status: OrderStatus.diantar,
        subtotal: 33000,
        deliveryFee: 5000,
        totalAmount: 38000,
        createdAt: jam(7, 55),
        items: const [
          SellerOrderItem(id: 'i8', menuId: 'menu-4', menuName: 'Nasi Ayam Geprek', unitPrice: 18000, quantity: 1),
          SellerOrderItem(id: 'i9', menuId: 'menu-1', menuName: 'Nasi Goreng Spesial', unitPrice: 15000, quantity: 1),
        ],
      ),
      SellerOrder(
        id: '006',
        buyerId: 'buyer-6',
        buyerName: 'Putri Ayu',
        tenantId: 'tenant-1',
        status: OrderStatus.selesai,
        subtotal: 15000,
        totalAmount: 15000,
        createdAt: jam(7, 20),
        items: const [
          SellerOrderItem(id: 'i10', menuId: 'menu-1', menuName: 'Nasi Goreng Spesial', unitPrice: 15000, quantity: 1),
        ],
      ),
      SellerOrder(
        id: '007',
        buyerId: 'buyer-7',
        buyerName: 'Fajar Nugroho',
        tenantId: 'tenant-1',
        status: OrderStatus.dibatalkan,
        subtotal: 6000,
        totalAmount: 6000,
        createdAt: jam(7, 5),
        items: const [
          SellerOrderItem(id: 'i11', menuId: 'menu-2', menuName: 'Es Teh Manis', unitPrice: 3000, quantity: 2),
        ],
      ),
    ];
  }

  Future<void> _wait() =>
      delay == Duration.zero ? Future<void>.value() : Future<void>.delayed(delay);

  @override
  Future<SellerTenant?> fetchMyTenant() async {
    await _wait();
    return _tenant;
  }

  @override
  Future<void> setTenantOpen(String tenantId, bool isOpen) async {
    await _wait();
    _tenant = _tenant.copyWith(isOpen: isOpen);
  }

  @override
  Future<SellerTenant> updateTenant(SellerTenant tenant) async {
    await _wait();
    _tenant = tenant;
    return tenant;
  }

  @override
  Future<String> uploadImage(Uint8List bytes, {required String fileName}) async {
    await _wait();
    throw UnsupportedError('Upload foto hanya tersedia saat terhubung ke Supabase.');
  }

  @override
  Future<List<SellerMenu>> fetchMenus(String tenantId) async {
    await _wait();
    return List.unmodifiable(_menus.where((m) => m.tenantId == tenantId));
  }

  @override
  Future<SellerMenu> createMenu(SellerMenu menu) async {
    await _wait();
    final created = menu.copyWith(id: 'menu-${_idCounter++}');
    _menus.add(created);
    return created;
  }

  @override
  Future<SellerMenu> updateMenu(SellerMenu menu) async {
    await _wait();
    final index = _menus.indexWhere((m) => m.id == menu.id);
    if (index == -1) throw StateError('Menu tidak ditemukan');
    _menus[index] = menu;
    return menu;
  }

  @override
  Future<void> deleteMenu(String menuId) async {
    await _wait();
    _menus.removeWhere((m) => m.id == menuId);
  }

  @override
  Future<List<SellerOrder>> fetchOrders(String tenantId) async {
    await _wait();
    final orders = _orders.where((o) => o.tenantId == tenantId).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return List.unmodifiable(orders);
  }

  @override
  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    await _wait();
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) throw StateError('Pesanan tidak ditemukan');
    _orders[index] = _orders[index].copyWith(status: status);
  }
}
