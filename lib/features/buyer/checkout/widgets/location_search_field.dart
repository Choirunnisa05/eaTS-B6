import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class LocationSearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool isSearching;
  final String? error;
  final VoidCallback onSearch;

  const LocationSearchField({
    super.key,
    required this.controller,
    required this.isSearching,
    required this.error,
    required this.onSearch,
  });

  static const navy = AppColors.primary;
  static const secondaryText = AppColors.textSecondary;
  static const borderColor = AppColors.border;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: borderColor),
          ),
          child: TextField(
            controller: controller,
            onSubmitted: (_) => onSearch(),
            style: const TextStyle(color: navy, fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Contoh: Departemen Informatika ITS...',
              hintStyle: const TextStyle(
                color: secondaryText,
                fontSize: 11,
              ),
              prefixIcon: const Icon(
                Icons.search,
                color: secondaryText,
                size: 20,
              ),
              suffixIcon: IconButton(
                onPressed: isSearching ? null : onSearch,
                icon: isSearching
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: navy,
                        ),
                      )
                    : const Icon(Icons.search, color: navy),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 13,
              ),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error!,
            style: const TextStyle(color: Colors.red, fontSize: 11),
          ),
        ],
      ],
    );
  }
}