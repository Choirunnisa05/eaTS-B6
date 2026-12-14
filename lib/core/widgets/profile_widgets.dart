// lib/core/widgets/profile_widgets.dart
// Widget bersama untuk layar Akun dan Edit Profil.
// Hanya memakai AppColors dan textTheme dari tema Kezia.

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ───────────────────────── Peran ─────────────────────────

/// Warna-warna persis dari Figma (dipakai di layar Akun dan Edit Profil).
const Color kProfileBg = AppColors.background;
const Color kProfileGray = AppColors.textSecondary;
const Color kBuyerBg = AppColors.background;

/// Nama font yang didaftarkan di pubspec.yaml.
const String kAppFontFamily = 'Plus Jakarta Sans';

enum EatsRole { buyer, seller, courier }

EatsRole parseRole(dynamic raw) {
  switch ('$raw'.toLowerCase()) {
    case 'seller':
    case 'penjual':
      return EatsRole.seller;
    case 'courier':
    case 'kurir':
      return EatsRole.courier;
    default:
      return EatsRole.buyer;
  }
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final letters = parts.take(2).map((p) => p[0].toUpperCase()).join();
  return letters.isEmpty ? '?' : letters;
}

// ───────────────────── Bingkai layar HP ─────────────────────

/// Membatasi lebar isi supaya di Chrome tampil seperti layar HP.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: child,
      ),
    );
  }
}

/// Memastikan layar profil memakai Plus Jakarta Sans dari aset proyek
/// (assets/PlusJakartaSans.ttf), sama dengan AppTheme, tanpa unduhan runtime.
class ProfileThemeScope extends StatelessWidget {
  const ProfileThemeScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        textTheme: base.textTheme.apply(fontFamily: kAppFontFamily),
        primaryTextTheme:
            base.primaryTextTheme.apply(fontFamily: kAppFontFamily),
      ),
      child: child,
    );
  }
}

// ───────────────────────── Kartu ─────────────────────────

/// Kartu putih bersudut membulat dengan bayangan lembut.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ───────────────────────── Avatar ─────────────────────────

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.size,
    required this.name,
    this.url,
    this.background = AppColors.lightBlue,
    this.foreground = AppColors.primary,
    this.ringColor,
    this.ringWidth = 2.5,
    this.ringGap = 4,
    this.fallbackAsset,
    this.badge,
  });

  final double size;
  final String name;
  final String? url;
  final Color background;
  final Color foreground;
  final Color? ringColor;
  final double ringWidth;
  final double ringGap;

  /// Foto bawaan bila pengguna belum punya avatar_url.
  final String? fallbackAsset;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final initials = Container(
      color: background,
      alignment: Alignment.center,
      child: Text(
        initialsOf(name),
        style: TextStyle(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );

    final Widget fallback = fallbackAsset == null
        ? initials
        : Image.asset(
            fallbackAsset!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => initials,
          );

    final hasUrl = url != null && url!.isNotEmpty;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(ringColor != null ? ringGap : 0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: ringColor != null
                  ? Border.all(color: ringColor!, width: ringWidth)
                  : null,
            ),
            child: ClipOval(
              child: hasUrl
                  ? Image.network(
                      url!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback,
                    )
                  : fallback,
            ),
          ),
          if (badge != null) Positioned(right: 0, bottom: 0, child: badge!),
        ],
      ),
    );
  }
}

/// Lencana kamera kecil di pojok avatar.
class CameraBadge extends StatelessWidget {
  const CameraBadge({
    super.key,
    this.background = AppColors.primary,
    this.iconColor = AppColors.textWhite,
    this.size = 28,
    this.borderWidth = 2,
  });

  final Color background;
  final Color iconColor;
  final double size;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: borderWidth),
      ),
      child: Icon(Icons.camera_alt, size: size * 0.5, color: iconColor),
    );
  }
}

// ───────────────────────── Teks bagian ─────────────────────────

/// Judul kecil huruf besar, contoh: PENGATURAN.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 11,
            height: 16 / 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: kProfileGray,
          ),
    );
  }
}

/// Judul bagian dengan garis biru di kiri, contoh: Informasi Pribadi.
class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.text, {
    super.key,
    this.barColor = const Color(0xFF3949AB),
    this.barHeight = 24,
    this.gap = 12,
  });
  final String text;
  final Color barColor;
  final double barHeight;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 5,
          height: barHeight,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        SizedBox(width: gap),
        Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
        ),
      ],
    );
  }
}

/// Chip peran, contoh: Pembeli eaTS.
class RoleChip extends StatelessWidget {
  const RoleChip({
    super.key,
    required this.label,
    this.icon,
    this.filled = false,
  });

  final String label;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? AppColors.textWhite : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? AppColors.primary : AppColors.lightBlue,
        borderRadius: BorderRadius.circular(filled ? 6 : 20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Form ─────────────────────────

InputDecoration profileInputDecoration({
  String? prefixText,
  Widget? suffix,
  bool outlined = false,
}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );

  return InputDecoration(
    filled: true,
    fillColor: outlined ? AppColors.surface : kProfileBg,
    isDense: false,
    contentPadding: EdgeInsets.symmetric(
        horizontal: 16, vertical: outlined ? 12.4 : 14.7),
    prefixText: prefixText,
    prefixStyle: const TextStyle(
      color: kProfileGray,
      fontSize: 14,
      fontWeight: FontWeight.w400,
    ),
    suffixIcon: suffix,
    border: border(outlined ? const Color(0xFFE9E9F3) : Colors.transparent),
    enabledBorder:
        border(outlined ? const Color(0xFFE9E9F3) : Colors.transparent),
    focusedBorder: border(AppColors.primary, 1.5),
  );
}

class ProfileField extends StatelessWidget {
  const ProfileField({
    super.key,
    required this.label,
    required this.controller,
    this.readOnly = false,
    this.keyboardType,
    this.prefixText,
    this.suffix,
    this.outlined = false,
  });

  final String label;
  final TextEditingController controller;
  final bool readOnly;
  final TextInputType? keyboardType;
  final String? prefixText;
  final Widget? suffix;

  /// true = gaya Pembeli (kotak putih bergaris, label abu-abu).
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              height: 1.5,
              fontWeight: outlined ? FontWeight.w600 : FontWeight.w700,
              color: outlined ? kProfileGray : AppColors.primary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          keyboardType: keyboardType,
          style: textTheme.bodyMedium?.copyWith(
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w400,
            color: readOnly && !outlined ? kProfileGray : AppColors.primary,
          ),
          decoration:
              profileInputDecoration(
                  prefixText: prefixText, suffix: suffix, outlined: outlined),
        ),
      ],
    );
  }
}

class SaveButton extends StatelessWidget {
  const SaveButton({
    super.key,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });
  final VoidCallback onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.textWhite,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: 8),
                  ],
                  const Text(
                    'Simpan Perubahan',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
      ),
    );
  }
}

// ───────────────────────── Navbar bawah ─────────────────────────

/// Navbar bawah umum (3 atau 4 tab) dengan garis kecil di tab aktif.
/// [buyerStyle]: gaya Pembeli (ikon 26, garis di antara ikon dan teks).
class ProfileBottomNav extends StatelessWidget {
  const ProfileBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    this.onTap,
    this.buyerStyle = false,
  });

  final List<(IconData, String)> items;
  final int currentIndex;
  final ValueChanged<int>? onTap;
  final bool buyerStyle;

  @override
  Widget build(BuildContext context) {
    final inactive =
        buyerStyle ? const Color(0xFFC4CAD6) : const Color(0xFFB5BCCC);
    final textTheme = Theme.of(context).textTheme;

    Widget bar(bool active) => Container(
          width: 24,
          height: 4,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(2),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Padding(
              padding: EdgeInsets.fromLTRB(8, buyerStyle ? 14.5 : 10, 8,
                  buyerStyle ? 16 : 12),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: InkWell(
                        onTap: () => onTap?.call(i),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              items[i].$1,
                              size: buyerStyle ? 26 : 24,
                              color: i == currentIndex
                                  ? AppColors.primary
                                  : inactive,
                            ),
                            if (buyerStyle) ...[
                              const SizedBox(height: 2),
                              bar(i == currentIndex),
                            ] else
                              const SizedBox(height: 4),
                            Text(
                              items[i].$2,
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                height: 14 / 11,
                                fontWeight: buyerStyle
                                    ? FontWeight.w700
                                    : (i == currentIndex
                                        ? FontWeight.w800
                                        : FontWeight.w500),
                                color: i == currentIndex
                                    ? AppColors.primary
                                    : inactive,
                              ),
                            ),
                            if (!buyerStyle) ...[
                              const SizedBox(height: 10),
                              bar(i == currentIndex),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}