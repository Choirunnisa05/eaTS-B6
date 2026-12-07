import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class RejectionConfirmationDialog extends StatefulWidget {
  const RejectionConfirmationDialog({super.key});

  static Future<String?> show(BuildContext context) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const RejectionConfirmationDialog(),
    );
  }

  @override
  State<RejectionConfirmationDialog> createState() =>
      _RejectionConfirmationDialogState();
}

class _RejectionConfirmationDialogState
    extends State<RejectionConfirmationDialog> {
  String? selectedReason;

  final TextEditingController otherReasonController = TextEditingController();

  final List<String> reasons = const [
    'Terlalu jauh dari lokasiku',
    'Sedang ada keperluan mendadak',
    'Kapasitas pesanan penuh',
    'Lainnya',
  ];

  bool get canReject {
    if (selectedReason == null) return false;

    if (selectedReason == 'Lainnya') {
      return otherReasonController.text.trim().isNotEmpty;
    }

    return true;
  }

  void _confirmRejection() {
    if (!canReject) return;

    final reason = selectedReason == 'Lainnya'
        ? otherReasonController.text.trim()
        : selectedReason!;

    Navigator.of(context).pop(reason);
  }

  @override
  void dispose() {
    otherReasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // WARNING ICON
              Center(
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.warning.withValues(alpha: 0.12),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    size: 34,
                    color: AppColors.warning,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // TITLE
              Center(
                child: Text(
                  'Tolak Pesanan Ini?',
                  style: textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 8),

              Center(
                child: Text(
                  'Pesanan akan diteruskan ke kurir lain '
                  'yang tersedia.',
                  style: textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 22),

              Text('Alasan penolakan', style: textTheme.titleMedium),

              const SizedBox(height: 10),

              // REJECTION REASONS
              RadioGroup<String>(
                groupValue: selectedReason,
                onChanged: (value) {
                  setState(() {
                    selectedReason = value;
                  });
                },
                child: Column(
                  children: reasons.map((reason) {
                    return RadioListTile<String>(
                      title: Text(reason, style: textTheme.bodySmall),
                      value: reason,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: AppColors.primary,
                    );
                  }).toList(),
                ),
              ),

              // OTHER REASON INPUT
              if (selectedReason == 'Lainnya') ...[
                const SizedBox(height: 8),
                TextField(
                  controller: otherReasonController,
                  maxLines: 3,
                  maxLength: 200,
                  onChanged: (_) {
                    setState(() {});
                  },
                  decoration: const InputDecoration(
                    hintText: 'Tulis alasanmu di sini...',
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // ACTION BUTTONS
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      child: const Text('Batal'),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: ElevatedButton(
                      onPressed: canReject ? _confirmRejection : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Ya, Tolak'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
