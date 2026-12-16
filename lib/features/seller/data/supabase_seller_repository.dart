import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/seller_menu.dart';
import '../models/seller_order.dart';
import '../models/seller_tenant.dart';
import 'seller_repository.dart';

/// Data halaman penjual dari Supabase (materi Week 3: select, insert,
/// update, delete).
///
/// Semua tabel dilindungi RLS, jadi penjual harus sudah login dan
/// `tenants.owner_id` harus sama dengan id akunnya.
class SupabaseSellerRepository implements SellerRepository {
  SupabaseSellerRepository({SupabaseClient? client})
      : _db = client ?? Supabase.instance.client;

  final SupabaseClient _db;

  /// Pesanan yang diambil paling banyak sekian, dari yang terbaru.
  static const _batasPesanan = 100;

  /// Bucket Supabase Storage untuk foto menu & warung
  /// (dibuat oleh supabase_storage_foto.sql).
  static const _bucketFoto = 'eats-images';

  String get _userId {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw const SellerRepositoryException('Kamu belum login sebagai penjual.');
    }
    return user.id;
  }

  // ------------------------------------------------------------------ Warung

  @override
  Future<SellerTenant?> fetchMyTenant() async {
    final row = await _db
        .from('tenants')
        .select()
        .eq('owner_id', _userId)
        .order('created_at', ascending: true)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;

    final tenant = SellerTenant.fromMap(row);

    // Rating dihitung dari tabel reviews. Kalau gagal dibaca (misalnya
    // terhalang RLS), halaman tetap tampil dengan rating 0.
    try {
      final reviews = await _db.from('reviews').select('rating').eq('tenant_id', tenant.id);
      if (reviews.isEmpty) return tenant;
      final total = reviews.fold<num>(0, (sum, r) => sum + ((r['rating'] as num?) ?? 0));
      return tenant.copyWith(rating: total / reviews.length, reviewCount: reviews.length);
    } catch (_) {
      return tenant;
    }
  }

  @override
  Future<void> setTenantOpen(String tenantId, bool isOpen) async {
    final rows = await _db
        .from('tenants')
        .update({'is_open': isOpen})
        .eq('id', tenantId)
        .select('id');
    _pastikanBerubah(rows, 'status warung');
  }

  @override
  Future<SellerTenant> updateTenant(SellerTenant tenant) async {
    final rows = await _db
        .from('tenants')
        .update({
          'name': tenant.name,
          'description': tenant.description,
          'address': tenant.address,
          'phone': tenant.phone,
          'image_url': tenant.imageUrl,
          'latitude': tenant.latitude,
          'longitude': tenant.longitude,
        })
        .eq('id', tenant.id)
        .select('id');
    _pastikanBerubah(rows, 'data warung');
    return tenant;
  }

  // -------------------------------------------------------------------- Foto

  @override
  Future<String> uploadImage(Uint8List bytes, {required String fileName}) async {
    final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
    final contentType = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    // Folder pertama = id penjual, supaya policy Storage hanya mengizinkan
    // pemilik menulis ke foldernya sendiri.
    final path = '$_userId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    try {
      await _db.storage.from(_bucketFoto).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: true),
          );
    } on StorageException catch (e) {
      throw SellerRepositoryException(
        'Foto gagal diunggah (${e.message}). Pastikan bucket "$_bucketFoto" '
        'sudah dibuat dengan supabase_storage_foto.sql.',
      );
    }
    return _db.storage.from(_bucketFoto).getPublicUrl(path);
  }

  // -------------------------------------------------------------------- Menu

  @override
  Future<List<SellerMenu>> fetchMenus(String tenantId) async {
    final rows = await _db
        .from('menus')
        .select()
        .eq('tenant_id', tenantId)
        .order('created_at', ascending: true);
    return rows.map(SellerMenu.fromMap).toList();
  }

  @override
  Future<SellerMenu> createMenu(SellerMenu menu) async {
    final row = await _db.from('menus').insert(menu.toMap()).select().single();
    return SellerMenu.fromMap(row);
  }

  @override
  Future<SellerMenu> updateMenu(SellerMenu menu) async {
    final values = menu.toMap()..remove('tenant_id');
    final rows = await _db.from('menus').update(values).eq('id', menu.id).select();
    _pastikanBerubah(rows, 'menu');
    return SellerMenu.fromMap(rows.first);
  }

  @override
  Future<void> deleteMenu(String menuId) async {
    try {
      final rows = await _db.from('menus').delete().eq('id', menuId).select('id');
      _pastikanBerubah(rows, 'menu');
    } on PostgrestException catch (e) {
      // 23503 = masih dipakai tabel lain (order_items.menu_id).
      if (e.code == '23503') {
        throw const SellerRepositoryException(
          'Menu ini sudah pernah dipesan, jadi tidak bisa dihapus. '
          'Matikan "Tampilkan Menu" untuk menyembunyikannya dari pembeli.',
        );
      }
      rethrow;
    }
  }

  // ----------------------------------------------------------------- Pesanan

  @override
  Future<List<SellerOrder>> fetchOrders(String tenantId) async {
    List<Map<String, dynamic>> rows;
    try {
      // profiles!buyer_id: ambil nama pembeli lewat kolom buyer_id
      // (orders punya dua relasi ke profiles: buyer_id dan courier_id).
      rows = await _queryPesanan(tenantId, '*, order_items(*), profiles!buyer_id(full_name)');
    } on PostgrestException {
      // Kalau relasi ke profiles tidak bisa dibaca, ambil tanpa nama pembeli.
      rows = await _queryPesanan(tenantId, '*, order_items(*)');
    }
    // Diambil dari yang terbaru, lalu dibalik supaya yang terlama di atas.
    return rows.map(SellerOrder.fromMap).toList().reversed.toList();
  }

  Future<List<Map<String, dynamic>>> _queryPesanan(String tenantId, String kolom) {
    return _db
        .from('orders')
        .select(kolom)
        .eq('tenant_id', tenantId)
        .order('created_at', ascending: false)
        .limit(_batasPesanan);
  }

  @override
  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    final rows = await _db
        .from('orders')
        .update({'status': status.dbValue})
        .eq('id', orderId)
        .select('id');
    _pastikanBerubah(rows, 'status pesanan');
  }

  // ------------------------------------------------------------------ Bantuan

  /// Update/delete yang ditolak RLS tidak menghasilkan error dari Supabase,
  /// hanya 0 baris yang berubah. Karena itu jumlah baris dicek di sini.
  void _pastikanBerubah(List<dynamic> rows, String apa) {
    if (rows.isEmpty) {
      throw SellerRepositoryException(
        'Perubahan $apa ditolak database. Pastikan kamu login sebagai pemilik '
        'warung dan aturan RLS mengizinkan.',
      );
    }
  }
}

/// Error dengan pesan yang bisa langsung ditampilkan ke pengguna.
class SellerRepositoryException implements Exception {
  const SellerRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
