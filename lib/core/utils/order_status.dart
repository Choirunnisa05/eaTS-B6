// lib/core/utils/order_status.dart
// Satu sumber kebenaran untuk nilai kolom orders.status.
//
// Database hanya menerima (constraint orders_status_check):
//   pending, confirmed, preparing, on_delivery, delivered, cancelled
//
// Alur yang dipakai semua peran:
//   pending      -> dibuat pembeli lewat checkout
//   preparing    -> diterima penjual (confirmed juga dianggap diproses)
//   on_delivery  -> diambil kurir dari warung
//   delivered    -> kurir menyerahkan pesanan ke pembeli
//   cancelled    -> dibatalkan pembeli (saat pending) atau ditolak penjual

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class OrderStatusValue {
  OrderStatusValue._();

  static const pending = 'pending';
  static const confirmed = 'confirmed';
  static const preparing = 'preparing';
  static const onDelivery = 'on_delivery';
  static const delivered = 'delivered';
  static const cancelled = 'cancelled';

  /// Status yang masih berjalan (belum selesai / batal).
  static const active = [pending, confirmed, preparing, onDelivery];
}

/// Tahap pesanan untuk stepper pembeli:
/// 0 Pesanan Masuk, 1 Diproses Penjual, 2 Diantar Kurir, 3 Tiba.
int orderStepOf(String? status) {
  switch (status) {
    case OrderStatusValue.confirmed:
    case OrderStatusValue.preparing:
      return 1;
    case OrderStatusValue.onDelivery:
      return 2;
    case OrderStatusValue.delivered:
      return 3;
    default:
      return 0;
  }
}

bool isOrderActive(String? status) => OrderStatusValue.active.contains(status);

/// Label status dalam Bahasa Indonesia untuk ditampilkan di UI.
String orderStatusLabel(String? status) {
  switch (status) {
    case OrderStatusValue.pending:
      return 'Menunggu Konfirmasi';
    case OrderStatusValue.confirmed:
    case OrderStatusValue.preparing:
      return 'Diproses Penjual';
    case OrderStatusValue.onDelivery:
      return 'Diantar Kurir';
    case OrderStatusValue.delivered:
      return 'Selesai';
    case OrderStatusValue.cancelled:
      return 'Dibatalkan';
    default:
      return 'Tidak Diketahui';
  }
}

/// Warna status. Warna fungsional (sukses, peringatan, error) tetap dibedakan.
Color orderStatusColor(String? status) {
  switch (status) {
    case OrderStatusValue.pending:
      return AppColors.warning;
    case OrderStatusValue.delivered:
      return AppColors.success;
    case OrderStatusValue.cancelled:
      return AppColors.error;
    default:
      return AppColors.primary;
  }
}

/// Kode pesanan yang sama di semua peran, contoh: ORD-3F9A1C.
String orderCodeOf(String id) {
  final short = id.replaceAll('-', '');
  return 'ORD-${(short.length > 6 ? short.substring(0, 6) : short).toUpperCase()}';
}
