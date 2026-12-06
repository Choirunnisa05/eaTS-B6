/// Data satu menu milik warung.
///
/// Kolom mengikuti tabel `menus` di Supabase:
/// id, tenant_id, name, description, category, price, stock, image_url,
/// is_available, created_at, preparation_time.
class SellerMenu {
  final String id;
  final String tenantId;
  final String name;
  final String description;
  final String category;

  /// Harga dalam Rupiah. Kolom `price` bertipe numeric, jadi dibulatkan.
  final int price;
  final int stock;
  final String? imageUrl;

  /// Toggle "Tampilkan Menu". Kalau false, menu disembunyikan dari pembeli.
  final bool isAvailable;

  /// Lama menyiapkan menu dalam menit (kolom `preparation_time`, wajib diisi).
  /// Dipakai untuk menghitung estimasi waktu pesanan.
  final int preparationTime;

  const SellerMenu({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.price,
    this.description = '',
    this.category = '',
    this.stock = 0,
    this.imageUrl,
    this.isAvailable = true,
    this.preparationTime = 10,
  });

  /// Menu baru yang belum disimpan (dipakai halaman Tambah Menu).
  bool get isNew => id.isEmpty;

  /// Stok habis: menu tetap tampil ke pembeli dengan label "Habis".
  bool get isOutOfStock => stock <= 0;

  factory SellerMenu.fromMap(Map<String, dynamic> map) {
    return SellerMenu(
      id: map['id'] as String,
      tenantId: map['tenant_id'] as String,
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? '',
      price: ((map['price'] as num?) ?? 0).round(),
      stock: ((map['stock'] as num?) ?? 0).toInt(),
      imageUrl: map['image_url'] as String?,
      isAvailable: map['is_available'] as bool? ?? true,
      preparationTime: ((map['preparation_time'] as num?) ?? 10).toInt(),
    );
  }

  /// Data untuk insert/update ke tabel `menus` (tanpa id dan created_at).
  Map<String, dynamic> toMap() {
    return {
      'tenant_id': tenantId,
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'stock': stock,
      'image_url': imageUrl,
      'is_available': isAvailable,
      'preparation_time': preparationTime,
    };
  }

  SellerMenu copyWith({
    String? id,
    String? tenantId,
    String? name,
    String? description,
    String? category,
    int? price,
    int? stock,
    String? imageUrl,
    bool? isAvailable,
    int? preparationTime,
  }) {
    return SellerMenu(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
      preparationTime: preparationTime ?? this.preparationTime,
    );
  }
}
