
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cart_item.dart';
import '../providers/cart_provider.dart';
import '../../checkout/screens/delivery_point_screen.dart';
import '../../checkout/screens/order_summary_screen.dart';
import '../../checkout/screens/voucher_selection_screen.dart';
import '../../../../core/theme/app_colors.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static const Color navy = AppColors.primary;
  static const Color background = AppColors.background;
  static const Color secondaryText = AppColors.textSecondary;
  static const Color borderColor = AppColors.border;
  static const Color danger = AppColors.error;
  static const Color voucherOrange = AppColors.warning;

  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String formatRupiah(int amount) {
    final value = amount.toString();
    final result = StringBuffer();

    for (int i = 0; i < value.length; i++) {
      result.write(value[i]);
      final remaining = value.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        result.write('.');
      }
    }

    return 'Rp$result';
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final items = cart.items;

    // Ongkir baru diketahui setelah titik antar dipilih (lihat DeliveryFee),
    // jadi di keranjang belum ikut dijumlahkan.
    const int shippingFee = 0;
    const int voucherDiscount = 0;

    final int total =
        cart.totalPrice + shippingFee - voucherDiscount;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Keranjang',
          style: TextStyle(
            color: navy,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: items.isEmpty
          ? _buildEmptyCart()
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pesanan Kamu',
                    style: TextStyle(
                      color: navy,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...items.map((item) => _buildMenuCard(item)),
                  const SizedBox(height: 20),
                  _buildSellerNote(),
                  const SizedBox(height: 16),
                  _buildVoucher(),
                  const SizedBox(height: 20),
                  _buildPaymentSummary(
                    subtotal: cart.totalPrice,
                    shippingFee: shippingFee,
                    voucherDiscount: voucherDiscount,
                    total: total,
                  ),
                ],
              ),
            ),
      bottomNavigationBar:
          items.isEmpty ? null : _buildBottomButton(),
    );
  }

  Widget _buildMenuCard(CartItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          _buildMenuImage(item.imageUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatRupiah(item.price),
                  style: const TextStyle(
                    color: navy,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                onPressed: () {
                  context
                      .read<CartProvider>()
                      .removeItem(item.menuId);
                },
                icon: const Icon(
                  Icons.delete_outline,
                  color: danger,
                  size: 20,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 28,
                  minHeight: 28,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _quantityButton(
                    icon: Icons.remove,
                    onPressed: () {
                      context
                          .read<CartProvider>()
                          .decreaseQuantity(item.menuId);
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    child: Text(
                      '${item.quantity}',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _quantityButton(
                    icon: Icons.add,
                    onPressed: () {
                      context.read<CartProvider>().addItem(
                            CartItem(
                              menuId: item.menuId,
                              tenantId: item.tenantId,
                              name: item.name,
                              imageUrl: item.imageUrl,
                              price: item.price,
                            ),
                          );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuImage(String? imageUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 66,
        height: 66,
        color: background,
        child: imageUrl != null && imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.restaurant,
                    color: secondaryText,
                    size: 28,
                  );
                },
              )
            : const Icon(
                Icons.restaurant,
                color: secondaryText,
                size: 28,
              ),
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.lightBlue,
          border: Border.all(color: borderColor),
        ),
        child: Icon(icon, size: 15, color: navy),
      ),
    );
  }

  Widget _buildSellerNote() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Catatan untuk Penjual',
          style: TextStyle(
            color: navy,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _noteController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Contoh: Tidak pedas, sambalnya dipisah...',
            hintStyle: const TextStyle(
              color: secondaryText,
              fontSize: 12,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: navy),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVoucher() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.confirmation_number_outlined,
            color: voucherOrange,
            size: 25,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Gunakan Voucher',
              style: TextStyle(
                color: navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const VoucherSelectionScreen(),
                ),
              );
            },
            child: const Text(
              'Pilih',
              style: TextStyle(
                color: navy,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSummary({
    required int subtotal,
    required int shippingFee,
    required int voucherDiscount,
    required int total,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Pembayaran',
            style: TextStyle(
              color: navy,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          _summaryRow('Subtotal', formatRupiah(subtotal)),
          const SizedBox(height: 10),
          _summaryRow(
            'Ongkos Kirim',
            shippingFee == 0
                ? 'Mulai Rp3.000'
                : formatRupiah(shippingFee),
          ),
          const SizedBox(height: 10),
          _summaryRow(
            'Diskon Voucher',
            formatRupiah(voucherDiscount),
            valueColor: Colors.green,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: borderColor),
          ),
          _summaryRow(
            'Total Pembayaran',
            formatRupiah(total),
            isBold: true,
            valueColor: navy,
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
    String title,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            color: secondaryText,
            fontSize: 12,
            fontWeight:
                isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? navy,
            fontSize: 12,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.shopping_cart_outlined,
              color: secondaryText,
              size: 72,
            ),
            const SizedBox(height: 16),
            const Text(
              'Keranjang masih kosong',
              style: TextStyle(
                color: navy,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Yuk, pilih menu favoritmu terlebih dahulu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: secondaryText,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: borderColor),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 46,
        child: ElevatedButton(
          onPressed: () async {
            final selection =
                await Navigator.push<DeliverySelection>(
              context,
              MaterialPageRoute(
                builder: (context) => const DeliveryPointScreen(),
              ),
            );

            if (!mounted || selection == null) return;

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OrderSummaryScreen(
                  delivery: selection,
                ),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Lanjut ke Pengiriman',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(width: 8),
              Icon(Icons.arrow_forward, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
