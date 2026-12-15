import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/courier_order.dart';

class CourierOrderSuccessScreen extends StatefulWidget {
  final CourierOrder order;
  final String buyerName;
  final int? dailyEarnings;
  final VoidCallback? onDone;

  const CourierOrderSuccessScreen({
    super.key,
    required this.order,
    this.buyerName = 'Pembeli',
    this.dailyEarnings,
    this.onDone,
  });

  @override
  State<CourierOrderSuccessScreen> createState() =>
      _CourierOrderSuccessScreenState();
}

class _CourierOrderSuccessScreenState extends State<CourierOrderSuccessScreen> {
  int _rating = 0;
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _rupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $formatted';
  }

  void _submitRating() {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih rating terlebih dahulu.')),
      );
      return;
    }

    // Rating dan komentar masih simulasi lokal.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Simulasi: rating berhasil dikirim.')),
    );

    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Pesanan Selesai'),
        backgroundColor: AppColors.surface,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),

              // IKON KEBERHASILAN
              Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, size: 52, color: Colors.white),
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'Pesanan Terkirim! 🎉',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),

              const SizedBox(height: 10),

              Text(
                'Pesanan #${widget.order.code} '
                'berhasil diantarkan ke ${widget.buyerName}.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),

              const SizedBox(height: 28),

              // PENGHASILAN PERJALANAN
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PENGHASILAN PERJALANAN INI',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      '+ ${_rupiah(widget.order.deliveryFee)}',
                      style: textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const Divider(color: Colors.white24, height: 28),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Hari Ini',
                          style: TextStyle(color: Colors.white70),
                        ),
                        Text(
                          widget.dailyEarnings == null
                              ? 'Belum tersedia'
                              : _rupiah(widget.dailyEarnings!),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // FORM RATING
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Text(
                      'Beri nilai perjalanan ini',
                      style: textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 14),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final value = index + 1;

                        return IconButton(
                          tooltip: 'Rating $value bintang',
                          onPressed: () {
                            setState(() {
                              _rating = value;
                            });
                          },
                          icon: Icon(
                            value <= _rating ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                            size: 32,
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: _commentController,
                      maxLines: 3,
                      maxLength: 250,
                      decoration: InputDecoration(
                        hintText: 'Tambah komentar...',
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _submitRating,
                  child: const Text('Kirim Rating'),
                ),
              ),

              const SizedBox(height: 10),

              TextButton(onPressed: widget.onDone, child: const Text('Lewati')),

              const SizedBox(height: 14),

              Text(
                'Mode simulasi — penghasilan dan rating '
                'belum tersimpan ke Supabase.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
