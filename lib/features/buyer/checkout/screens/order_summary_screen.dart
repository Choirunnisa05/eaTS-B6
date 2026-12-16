
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../screens/order_status_screen.dart';
import '../../cart/providers/cart_provider.dart';
import 'delivery_point_screen.dart';
import '../../../../core/theme/app_colors.dart';

class OrderSummaryScreen extends StatefulWidget {
  final DeliverySelection delivery;

  const OrderSummaryScreen({
    super.key,
    required this.delivery,
  });

  @override
  State<OrderSummaryScreen> createState() =>
      _OrderSummaryScreenState();
}

class _OrderSummaryScreenState extends State<OrderSummaryScreen> {
  static const Color navy = AppColors.primary;
  static const Color background = AppColors.background;
  static const Color secondaryText = AppColors.textSecondary;
  static const Color borderColor = AppColors.border;
  static const Color lightBlue = AppColors.lightBlue;
  static const Color pinRed = AppColors.error;
  static const Color green = AppColors.success;

  late DeliverySelection _delivery;

  bool _isSubmitting = false;

  final SupabaseClient _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _delivery = widget.delivery;
  }

  String _rupiah(int amount) {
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

  /// Estimasi tiba = waktu persiapan menu terlama + waktu antar dari warung.
  String _estimatedArrival() {
    final duration = _delivery.durationInSeconds;
    final preparation = _delivery.preparationMinutes;

    if (duration == null) {
      // Rute belum bisa dihitung: tampilkan minimal waktu persiapannya.
      return preparation > 0 ? '~$preparation Menit + antar' : 'Belum tersedia';
    }

    final minutes = (duration / 60).ceil() + preparation;

    if (minutes <= 0) return 'Kurang dari 1 menit';

    return '~$minutes Menit';
  }

  Future<void> _changeDelivery() async {
    if (_isSubmitting) return;

    final result = await Navigator.push<DeliverySelection>(
      context,
      MaterialPageRoute(
        builder: (context) => const DeliveryPointScreen(),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      _delivery = result;
    });
  }

  Future<void> _confirmOrder() async {
    if (_isSubmitting) return;

    final cart = context.read<CartProvider>();
    final items = cart.items;

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keranjang pesanan masih kosong.'),
        ),
      );
      return;
    }

    // Pastikan buyer sudah login.
    final user = _supabase.auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan login terlebih dahulu untuk membuat pesanan.',
          ),
        ),
      );
      return;
    }

    // Satu pesanan hanya boleh berasal dari satu warung.
    final tenantIds = items
        .map((item) => item.tenantId)
        .toSet();

    if (tenantIds.length != 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Keranjang hanya dapat berisi menu dari satu warung.',
          ),
        ),
      );
      return;
    }

    final tenantId = tenantIds.first;

    // Siapkan alamat pengantaran.
    final deliveryAddress =
        _delivery.locationAddress.trim().isEmpty
            ? _delivery.locationName
            : '${_delivery.locationName}, '
                '${_delivery.locationAddress}';

    // Siapkan rincian menu untuk dikirim ke RPC.
    final orderItems = items.map((item) {
      return {
        'menu_id': item.menuId,
        'quantity': item.quantity,
      };
    }).toList();

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _supabase.rpc(
        'create_order_with_items',
        params: {
          'p_tenant_id': tenantId,
          'p_delivery_address': deliveryAddress,
          'p_delivery_notes': _delivery.additionalNote,
          'p_delivery_latitude': _delivery.latitude,
          'p_delivery_longitude': _delivery.longitude,
          'p_delivery_fee': _delivery.deliveryFee,
          'p_items': orderItems,
        },
      );

      // Pesanan berhasil tersimpan.
      // Keranjang hanya dikosongkan setelah RPC berhasil.
      cart.clearCart();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: green,
                  size: 55,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pesanan Berhasil!',
                  style: TextStyle(
                    color: navy,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pesananmu berhasil disimpan. '
                  'Silakan tunggu konfirmasi dari warung.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    child: const Text('Lihat Status Pesanan'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (!mounted) return;

      // Tutup Keranjang & Konfirmasi, lalu buka Status Pesanan.
      // Tanpa orderId, OrderStatusScreen memuat pesanan terbaru pembeli,
      // yaitu pesanan yang baru saja dibuat oleh RPC di atas.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const OrderStatusScreen()),
        (route) => route.isFirst,
      );
    } on PostgrestException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan pesanan: ${error.message}',
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Terjadi kesalahan: $error',
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    final subtotal = cart.totalPrice;
    final totalProducts = cart.totalItems;

    // Ongkir dihitung dari jarak warung -> titik antar (DeliveryFee),
    // nilai yang sama dikirim ke RPC sebagai p_delivery_fee.
    final int shippingFee = _delivery.deliveryFee;
    final total = subtotal + shippingFee;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 8,
        title: const Text(
          'Konfirmasi Pesanan',
          style: TextStyle(
            color: navy,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        children: [
          _buildEstimatedArrival(),
          const SizedBox(height: 14),
          _buildInformationBanner(),
          const SizedBox(height: 16),
          _buildDeliveryCard(),
          const SizedBox(height: 14),
          _buildOrderCard(
            items: cart.items,
            subtotal: subtotal,
            shippingFee: shippingFee,
            total: total,
          ),
          const SizedBox(height: 14),
          _buildPaymentCard(),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(
        total: total,
        totalProducts: totalProducts,
        isCartEmpty: cart.items.isEmpty,
      ),
    );
  }

  Widget _buildEstimatedArrival() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.schedule,
              color: navy,
              size: 19,
            ),
            const SizedBox(width: 9),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ESTIMASI TIBA',
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  _estimatedArrival(),
                  style: const TextStyle(
                    color: navy,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInformationBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: lightBlue,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            color: navy,
            size: 19,
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Pastikan kamu berada di titik antar saat '
              'pesanan tiba agar kurir mudah menemukanmu.',
              style: TextStyle(
                color: navy,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'TITIK PENGANTARAN',
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              TextButton(
                onPressed: _isSubmitting ? null : _changeDelivery,
                style: TextButton.styleFrom(
                  foregroundColor: navy,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(40, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Ubah',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on,
                color: pinRed,
                size: 25,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _delivery.locationName,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_delivery.locationAddress.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        _delivery.locationAddress,
                        style: const TextStyle(
                          color: secondaryText,
                          fontSize: 10,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (_delivery.additionalNote.isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Text(
                        'Catatan: ${_delivery.additionalNote}',
                        style: const TextStyle(
                          color: secondaryText,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard({
    required List<dynamic> items,
    required int subtotal,
    required int shippingFee,
    required int total,
  }) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.storefront_outlined,
                color: navy,
                size: 19,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Detail Pesanan',
                  style: TextStyle(
                    color: navy,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '${item.quantity}x',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      item.name,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _rupiah(item.subtotal),
                    style: const TextStyle(
                      color: navy,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(color: borderColor, height: 18),
          _summaryRow(
            'Subtotal',
            _rupiah(subtotal),
          ),
          const SizedBox(height: 10),
          _summaryRow(
            'Ongkos Kirim',
            _delivery.distanceInMeters == null
                ? '${_rupiah(shippingFee)} (tarif dasar)'
                : _rupiah(shippingFee),
          ),
          const Divider(color: borderColor, height: 25),
          _summaryRow(
            'Total Pembayaran',
            _rupiah(total),
            bold: true,
            large: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard() {
    return _card(
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF8EF),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.payments_outlined,
              color: green,
              size: 22,
            ),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'METODE PEMBAYARAN',
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Bayar di Tempat (COD)',
                  style: TextStyle(
                    color: navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.check_circle,
            color: green,
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar({
    required int total,
    required int totalProducts,
    required bool isCartEmpty,
  }) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: borderColor),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Harga',
                        style: TextStyle(
                          color: secondaryText,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _rupiah(total),
                        style: const TextStyle(
                          color: navy,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$totalProducts Produk',
                  style: const TextStyle(
                    color: secondaryText,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: isCartEmpty || _isSubmitting
                    ? null
                    : _confirmOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade400,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Pesan Sekarang',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons.send,
                            size: 16,
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }

  Widget _summaryRow(
    String label,
    String value, {
    bool bold = false,
    bool large = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? navy : secondaryText,
              fontSize: large ? 13 : 11,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
            color: navy,
            fontSize: large ? 14 : 11,
            fontWeight: bold ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
