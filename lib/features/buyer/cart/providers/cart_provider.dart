
import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  // Mengambil daftar item keranjang
  List<CartItem> get items => List.unmodifiable(_items);

  // Menghitung jumlah seluruh item
  int get totalItems =>
      _items.fold(0, (total, item) => total + item.quantity);

  // Menghitung total harga
  int get totalPrice =>
      _items.fold(0, (total, item) => total + item.subtotal);

  // Menambahkan item ke keranjang
  void addItem(CartItem newItem) {
    final index = _items.indexWhere(
      (item) => item.menuId == newItem.menuId,
    );

    if (index >= 0) {
      _items[index].quantity += newItem.quantity;
    } else {
      _items.add(newItem);
    }

    notifyListeners();
  }

  // Mengurangi kuantitas item
  void decreaseQuantity(String menuId) {
    final index = _items.indexWhere(
      (item) => item.menuId == menuId,
    );

    if (index < 0) return;

    if (_items[index].quantity > 1) {
      _items[index].quantity--;
    } else {
      _items.removeAt(index);
    }

    notifyListeners();
  }

  // Menghapus item
  void removeItem(String menuId) {
    _items.removeWhere((item) => item.menuId == menuId);
    notifyListeners();
  }

  // Mengosongkan keranjang
  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
