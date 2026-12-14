/// Data warung milik penjual.
///
/// Kolom mengikuti tabel `tenants` di Supabase:
/// id, owner_id, name, description, address, phone, image_url, is_open,
/// created_at.
///
/// [rating] dan [reviewCount] tidak ada di tabel `tenants`. Nilainya dihitung
/// dari tabel `reviews` (rata-rata kolom rating untuk tenant ini).
class SellerTenant {
  final String id;
  final String? ownerId;
  final String name;
  final String description;
  final String address;
  final String phone;
  final String? imageUrl;
  final bool isOpen;
  final double rating;
  final int reviewCount;

  const SellerTenant({
    required this.id,
    required this.name,
    this.ownerId,
    this.description = '',
    this.address = '',
    this.phone = '',
    this.imageUrl,
    this.isOpen = true,
    this.rating = 0,
    this.reviewCount = 0,
  });

  factory SellerTenant.fromMap(Map<String, dynamic> map) {
    return SellerTenant(
      id: map['id'] as String,
      ownerId: map['owner_id'] as String?,
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      address: map['address'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      imageUrl: map['image_url'] as String?,
      isOpen: map['is_open'] as bool? ?? false,
    );
  }

  SellerTenant copyWith({
    String? name,
    String? description,
    String? address,
    String? phone,
    String? imageUrl,
    bool? isOpen,
    double? rating,
    int? reviewCount,
  }) {
    return SellerTenant(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      imageUrl: imageUrl ?? this.imageUrl,
      isOpen: isOpen ?? this.isOpen,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
    );
  }
}
