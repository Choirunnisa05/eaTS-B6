
class CartItem {
  final String menuId;
  final String tenantId;
  final String name;
  final String? imageUrl;
  final int price;
  int quantity;

  CartItem({
    required this.menuId,
    required this.tenantId,
    required this.name,
    this.imageUrl,
    required this.price,
    this.quantity = 1,
  });

  int get subtotal => price * quantity;
}
