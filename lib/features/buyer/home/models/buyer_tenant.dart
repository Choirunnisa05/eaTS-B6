import 'package:supabase_flutter/supabase_flutter.dart';

enum BuyerCategory {
  all('Semua', []),
  rice('Nasi', ['nasi', 'rice']),
  noodles('Mie', ['mie', 'mi', 'noodle']),
  drinks('Minuman', ['minuman', 'drink', 'beverage', 'kopi', 'teh', 'jus']),
  snacks('Snack', ['snack', 'camilan', 'jajanan', 'dessert']);

  const BuyerCategory(this.label, this.keywords);

  final String label;
  final List<String> keywords;

  bool matches(String? category, String name) {
    if (this == all) return true;
    final words = '${category ?? ''} $name'.toLowerCase().split(RegExp(r'\W+'));
    return keywords.any(words.contains);
  }
}

class BuyerTenant {
  const BuyerTenant({
    required this.id,
    required this.name,
    required this.isOpen,
    this.description,
    this.address,
    this.imageUrl,
    this.rating,
    this.menus = const [],
  });

  final String id;
  final String name;
  final bool isOpen;
  final String? description, address, imageUrl;
  final double? rating;
  final List<({String name, String? category})> menus;

  bool matches(String query, BuyerCategory category, {required bool openOnly}) {
    if (openOnly && !isOpen) return false;
    final relevantMenus = menus.where(
      (menu) => category.matches(menu.category, menu.name),
    );
    if (category != BuyerCategory.all && relevantMenus.isEmpty) return false;
    return name.toLowerCase().contains(query) ||
        relevantMenus.any((menu) => menu.name.toLowerCase().contains(query));
  }

  static Future<List<BuyerTenant>> load(SupabaseClient client) async {
    const columns = 'id,name,description,address,image_url,is_open,'
        'menus(name,category,is_available)';
    try {
      final rows = await client
          .from('tenants')
          .select('$columns,reviews(rating)')
          .order('name');
      return rows.map(BuyerTenant.fromJson).toList();
    } on PostgrestException catch (error) {
      if (error.code != '42501') rethrow;
      // Some roles can browse warung and menus while reviews remain private.
      final rows = await client.from('tenants').select(columns).order('name');
      return rows.map(BuyerTenant.fromJson).toList();
    }
  }

  factory BuyerTenant.fromJson(Map<String, dynamic> row) {
    final ratings = (row['reviews'] as List<dynamic>? ?? const [])
        .map((review) => (review as Map)['rating'])
        .whereType<num>();
    final menus = (row['menus'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .where((menu) => menu['is_available'] == true);
    return BuyerTenant(
      id: row['id'] as String,
      name: row['name'] as String,
      description: row['description'] as String?,
      address: row['address'] as String?,
      imageUrl: row['image_url'] as String?,
      isOpen: row['is_open'] == true,
      rating: ratings.isEmpty
          ? null
          : ratings.reduce((a, b) => a + b) / ratings.length,
      menus: menus
          .map(
            (menu) => (
              name: menu['name'] as String,
              category: menu['category'] as String?,
            ),
          )
          .toList(),
    );
  }
}
