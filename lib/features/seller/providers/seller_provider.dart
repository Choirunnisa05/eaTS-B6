import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../data/seller_repository.dart';
import '../models/seller_menu.dart';
import '../models/seller_order.dart';
import '../models/seller_tenant.dart';

/// App state halaman penjual: data warung, daftar menu, dan pesanan.
///
/// Disimpan di satu tempat supaya halaman Pesanan, Outlet, dan Edit Menu
/// selalu menampilkan data yang sama (materi Week 4: Provider).
class SellerProvider extends ChangeNotifier {
  SellerProvider(this._repository, {this.restoreStockOnReject = true});

  final SellerRepository _repository;

  /// Kembalikan stok menu dari aplikasi saat pesanan ditolak.
  /// False untuk Supabase, karena trigger database sudah mengurangi stok saat
  /// checkout dan mengembalikannya saat pesanan dibatalkan.
  final bool restoreStockOnReject;

  SellerTenant? _tenant;
  List<SellerMenu> _menus = const [];
  List<SellerOrder> _orders = const [];
  bool _isLoading = false;
  String? _error;

  SellerTenant? get tenant => _tenant;
  List<SellerMenu> get menus => _menus;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Kategori yang muncul di kartu warung, diambil dari kategori menu.
  List<String> get categories {
    final result = <String>{};
    for (final menu in _menus) {
      if (menu.category.trim().isNotEmpty) result.add(menu.category.trim());
    }
    return result.toList();
  }

  List<SellerOrder> ordersFor(SellerOrderTab tab) {
    return _orders.where((o) => tab.statuses.contains(o.status)).toList();
  }

  int countFor(SellerOrderTab tab) => ordersFor(tab).length;

  // ---------------------------------------------------------------- Muat data

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final tenant = await _repository.fetchMyTenant();
      _tenant = tenant;
      if (tenant == null) {
        _menus = const [];
        _orders = const [];
      } else {
        _menus = await _repository.fetchMenus(tenant.id);
        _orders = await _repository.fetchOrders(tenant.id);
      }
    } catch (e) {
      _error = 'Gagal memuat data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memuat ulang data warung & pesanan tanpa spinner penuh
  /// (dipakai pengecekan berkala dan saat pindah tab).
  Future<void> refreshOrders() async {
    if (_isLoading) return;
    try {
      final tenant = await _repository.fetchMyTenant();
      _tenant = tenant;
      if (tenant == null) {
        _orders = const [];
        _menus = const [];
      } else {
        _orders = await _repository.fetchOrders(tenant.id);
        // Stok berubah saat pembeli checkout, jadi menu ikut dimuat ulang.
        _menus = await _repository.fetchMenus(tenant.id);
      }
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = 'Gagal memuat pesanan: $e';
      notifyListeners();
    }
  }

  // ---------------------------------------------------------- Status warung

  Future<void> setOpen(bool isOpen) async {
    final before = _tenant;
    if (before == null || before.isOpen == isOpen) return;
    _tenant = before.copyWith(isOpen: isOpen);
    notifyListeners();
    try {
      await _repository.setTenantOpen(before.id, isOpen);
    } catch (_) {
      _tenant = before;
      notifyListeners();
      rethrow;
    }
  }

  /// Menyimpan perubahan data warung (halaman Edit Warung).
  Future<void> updateTenant(SellerTenant updated) async {
    final saved = await _repository.updateTenant(updated);
    _tenant = saved;
    notifyListeners();
  }

  /// Mengunggah foto lalu mengembalikan URL-nya untuk disimpan di menu/warung.
  Future<String> uploadImage(Uint8List bytes, String fileName) {
    return _repository.uploadImage(bytes, fileName: fileName);
  }

  // -------------------------------------------------------------------- Menu

  SellerMenu? menuById(String id) {
    for (final menu in _menus) {
      if (menu.id == id) return menu;
    }
    return null;
  }

  Future<void> addMenu(SellerMenu draft) async {
    final tenant = _tenant;
    if (tenant == null) throw StateError('Data warung belum dimuat');
    final created = await _repository.createMenu(draft.copyWith(tenantId: tenant.id));
    _menus = [..._menus, created];
    notifyListeners();
  }

  Future<void> saveMenu(SellerMenu menu) async {
    final saved = await _repository.updateMenu(menu);
    _replaceMenu(saved);
  }

  Future<void> deleteMenu(String menuId) async {
    await _repository.deleteMenu(menuId);
    _menus = _menus.where((m) => m.id != menuId).toList();
    notifyListeners();
  }

  /// Tombol − dan + di daftar menu.
  Future<void> changeStock(SellerMenu menu, int delta) {
    final newStock = (menu.stock + delta).clamp(0, 9999);
    return _updateMenuOptimistic(menu, menu.copyWith(stock: newStock));
  }

  /// Toggle tampilkan/sembunyikan menu di daftar menu.
  Future<void> setMenuAvailable(SellerMenu menu, bool isAvailable) {
    return _updateMenuOptimistic(menu, menu.copyWith(isAvailable: isAvailable));
  }

  /// Ubah tampilan dulu supaya terasa cepat, lalu simpan.
  /// Kalau gagal, tampilan dikembalikan ke nilai sebelumnya.
  Future<void> _updateMenuOptimistic(SellerMenu before, SellerMenu after) async {
    if (before.stock == after.stock && before.isAvailable == after.isAvailable) {
      return;
    }
    _replaceMenu(after);
    try {
      await _repository.updateMenu(after);
    } catch (_) {
      _replaceMenu(before);
      rethrow;
    }
  }

  void _replaceMenu(SellerMenu updated) {
    _menus = [for (final m in _menus) m.id == updated.id ? updated : m];
    notifyListeners();
  }

  // ----------------------------------------------------------------- Pesanan

  /// Terima pesanan: status menjadi `preparing` (sedang disiapkan penjual).
  Future<void> acceptOrder(SellerOrder order) => _setOrderStatus(order, OrderStatus.diproses);

  /// Tolak pesanan: pindah ke tab Batal dan stok menu dikembalikan
  /// (laporan Bab 2.2.7.3).
  ///
  /// Dengan Supabase, stok dikembalikan oleh trigger database
  /// (`restoreStockOnReject` = false), lalu menu cukup dimuat ulang.
  /// Data contoh (DummySellerRepository) tetap mengembalikan stok di sini.
  Future<void> rejectOrder(SellerOrder order) async {
    await _setOrderStatus(order, OrderStatus.dibatalkan);
    if (!restoreStockOnReject) {
      final tenant = _tenant;
      if (tenant != null) {
        _menus = await _repository.fetchMenus(tenant.id);
        notifyListeners();
      }
      return;
    }
    for (final item in order.items) {
      final menu = item.menuId == null ? null : menuById(item.menuId!);
      if (menu == null) continue;
      final restored = menu.copyWith(stock: menu.stock + item.quantity);
      await _repository.updateMenu(restored);
      _replaceMenu(restored);
    }
  }

  Future<void> _setOrderStatus(SellerOrder order, OrderStatus status) async {
    final before = order;
    _replaceOrder(order.copyWith(status: status));
    try {
      await _repository.updateOrderStatus(order.id, status);
    } catch (_) {
      _replaceOrder(before);
      rethrow;
    }
  }

  void _replaceOrder(SellerOrder updated) {
    _orders = [for (final o in _orders) o.id == updated.id ? updated : o];
    notifyListeners();
  }
}
