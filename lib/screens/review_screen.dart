import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/app_card.dart';
import '../services/order_service.dart';
import '../services/review_service.dart';

/// Warna teks gelap. Sama dengan yang dipakai di layar Status dan Pesanan Tiba.
/// Belum ada di AppColors (punya Kezia), jadi didefinisikan lokal dulu.
const _ink = AppColors.primary;

/// Layar "Beri Ulasan": rating makanan, tag, rating kurir, dan komentar.
/// Dibuka dari tombol "Konfirmasi Sudah Diterima" di OrderArrivedScreen.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _orderService = OrderService();
  final _reviewService = ReviewService();
  BuyerOrder? _order;
  bool _alreadyReviewed = false;
  bool _sending = false;

  static const List<String> _ratingLabels = [
    'Buruk',
    'Kurang',
    'Cukup',
    'Bagus',
    'Luar Biasa',
  ];

  static const List<String> _allTags = [
    'Porsi Pas',
    'Cepat',
    'Ramah',
    'Makanan Enak',
    'Sesuai Pesanan',
  ];

  // Nilai awal disamakan dengan tampilan di Figma.
  // Kalau mau mulai dari kosong: ubah ke 0 dan {}.
  int _foodRating = 5;
  int _courierRating = 5;
  final Set<String> _selectedTags = {
    'Porsi Pas',
    'Cepat',
    'Makanan Enak',
    'Sesuai Pesanan',
  };
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    try {
      final order = await _orderService.getOrderById(widget.orderId);
      final existing = await _reviewService.getReviewByOrder(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _alreadyReviewed = existing != null;
      });
    } catch (e) {
      debugPrint('Gagal memuat data ulasan: $e');
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _toggleTag(String tag) {
    setState(() {
      if (!_selectedTags.remove(tag)) _selectedTags.add(tag);
    });
  }

  Future<void> _submit() async {
    final order = _order;
    if (_sending) return;
    if (order == null || _foodRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Beri rating makanan terlebih dahulu.'),
      ));
      return;
    }
    if (_alreadyReviewed) {
      _finish();
      return;
    }
    setState(() => _sending = true);
    // Tabel reviews hanya punya satu rating (untuk warung). Tag dan rating
    // kurir disimpan di komentar supaya tidak hilang.
    final note = _commentController.text.trim();
    final comment = [
      if (_selectedTags.isNotEmpty) _selectedTags.join(', '),
      if (_courierRating > 0) 'Kurir: $_courierRating/5',
      if (note.isNotEmpty) note,
    ].join(' · ');
    try {
      await _reviewService.addReview(
        orderId: order.id,
        tenantId: order.tenantId,
        rating: _foodRating,
        comment: comment,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Terima kasih atas ulasanmu!')),
      );
      _finish();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ulasan gagal dikirim: $e')),
      );
    }
  }

  void _skip() => _finish();

  void _finish() {
    // Kembali ke halaman utama pembeli (tab Aktivitas tetap menyimpan riwayat).
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          // Dibatasi lebarnya supaya di Chrome tampil seperti layar HP.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                const _ReviewHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Column(
                      children: [
                        _OrderInfoCard(
                          orderCode: _order?.code ?? '...',
                          tenantName: _order?.tenantName ?? 'Memuat...',
                          note: _alreadyReviewed
                              ? 'Kamu sudah memberi ulasan untuk pesanan ini'
                              : 'Pesanan sudah diterima',
                        ),
                        const SizedBox(height: 28),
                        _FoodRatingCard(
                          rating: _foodRating,
                          label: _foodRating == 0
                              ? 'Ketuk bintang untuk menilai'
                              : _ratingLabels[_foodRating - 1],
                          onChanged: (v) => setState(() => _foodRating = v),
                        ),
                        const SizedBox(height: 20),
                        _TagChips(
                          tags: _allTags,
                          selected: _selectedTags,
                          onToggle: _toggleTag,
                        ),
                        const SizedBox(height: 20),
                        _CourierRatingCard(
                          name: _order?.courierName ?? 'Kurir eaTS',
                          rating: _courierRating,
                          onChanged: (v) => setState(() => _courierRating = v),
                        ),
                        const SizedBox(height: 20),
                        _CommentCard(controller: _commentController),
                        const SizedBox(height: 28),
                        _SubmitSection(onSubmit: _submit, onSkip: _skip),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bagian atas putih: tombol kembali + judul.
class _ReviewHeader extends StatelessWidget {
  const _ReviewHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.background,
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.arrow_back,
                  color: AppColors.primary, size: 22),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            'Beri Ulasan',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

/// Kartu info pesanan: foto warung, kode pesanan, nama warung, keterangan.
class _OrderInfoCard extends StatelessWidget {
  const _OrderInfoCard({
    required this.orderCode,
    required this.tenantName,
    required this.note,
  });

  final String orderCode;
  final String tenantName;
  final String note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/images/warung.png',
              width: 52,
              height: 52,
              fit: BoxFit.cover,
              // Kalau gambar gagal dimuat, tampilkan ikon warung.
              errorBuilder: (context, error, stackTrace) => Container(
                width: 52,
                height: 52,
                color: AppColors.lightBlue,
                child: const Icon(Icons.storefront_rounded,
                    color: AppColors.primary, size: 26),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PESANAN #$orderCode',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tenantName,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  note,
                  style: textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Deretan 5 bintang yang bisa diketuk. Dipakai untuk rating makanan dan kurir.
class _StarRow extends StatelessWidget {
  const _StarRow({
    required this.rating,
    required this.onChanged,
    required this.size,
    required this.gap,
  });

  final int rating;
  final ValueChanged<int> onChanged;
  final double size;

  /// Jarak horizontal di kiri dan kanan tiap bintang.
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            onTap: () => onChanged(i),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: gap),
              child: Icon(
                Icons.star_rounded,
                size: size,
                color: i <= rating ? AppColors.primary : AppColors.border,
              ),
            ),
          ),
      ],
    );
  }
}

/// Kartu "Bagaimana Rasa Makanannya?" + bintang.
class _FoodRatingCard extends StatelessWidget {
  const _FoodRatingCard({
    required this.rating,
    required this.label,
    required this.onChanged,
  });

  final int rating;
  final String label;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      child: Column(
        children: [
          Text(
            'Bagaimana Rasa Makanannya?',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          _StarRow(rating: rating, onChanged: onChanged, size: 34, gap: 6),
        ],
      ),
    );
  }
}

/// Chip tag yang bisa dipilih lebih dari satu.
class _TagChips extends StatelessWidget {
  const _TagChips({
    required this.tags,
    required this.selected,
    required this.onToggle,
  });

  final List<String> tags;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 10,
      children: [
        for (final tag in tags)
          GestureDetector(
            onTap: () => onToggle(tag),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: selected.contains(tag)
                    ? AppColors.primary
                    : AppColors.lightBlue,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                tag,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: selected.contains(tag)
                          ? AppColors.textWhite
                          : AppColors.textSecondary,
                    ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Kartu rating kurir: foto, nama, dan 5 bintang kecil.
class _CourierRatingCard extends StatelessWidget {
  const _CourierRatingCard({
    required this.name,
    required this.rating,
    required this.onChanged,
  });

  final String name;
  final int rating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          ClipOval(
            child: Image.asset(
              'assets/images/rizky.png',
              width: 42,
              height: 42,
              fit: BoxFit.cover,
              // Kalau gambar gagal dimuat, tampilkan ikon orang.
              errorBuilder: (context, error, stackTrace) =>
                  const CircleAvatar(
                radius: 21,
                backgroundColor: AppColors.lightBlue,
                child:
                    Icon(Icons.person, size: 24, color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'KURIR',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  name,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          _StarRow(rating: rating, onChanged: onChanged, size: 20, gap: 2),
        ],
      ),
    );
  }
}

/// Kartu kolom komentar + tombol kamera.
class _CommentCard extends StatelessWidget {
  const _CommentCard({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: controller,
            minLines: 4,
            maxLines: 6,
            style: textTheme.bodyMedium?.copyWith(color: _ink),
            // Tema global punya border dan isian putih. Di sini dimatikan
            // karena border sudah ada di AppCard.
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: 'Ceritakan pengalamanmu... (Opsional)',
              hintStyle: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.background,
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.photo_camera,
                    size: 16, color: AppColors.textSecondary),
                onPressed: () {}, // TODO: tambah foto ulasan
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol "Kirim Ulasan" dan tautan "Lewati".
class _SubmitSection extends StatelessWidget {
  const _SubmitSection({required this.onSubmit, required this.onSkip});
  final VoidCallback onSubmit;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ElevatedButton(
          onPressed: onSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textWhite,
            minimumSize: const Size.fromHeight(56),
            elevation: 8,
            shadowColor: AppColors.primary.withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: const Text(
            'Kirim Ulasan',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: onSkip,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
          ),
          child: const Text(
            'Lewati',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}