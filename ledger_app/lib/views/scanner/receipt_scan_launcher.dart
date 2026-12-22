import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/app_feedback.dart';
import '../../services/receipt_scanner_service.dart';
import '../transactions/add_edit_transaction_dialog.dart';

class ReceiptScanLauncher {
  ReceiptScanLauncher._();

  static Future<void> show(BuildContext context) async {
    if (kIsWeb) {
      AppFeedback.showInfo(
        context,
        'On-device ML Kit Receipt OCR is available on Android & iOS mobile devices.',
      );
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Scan Receipt (On-Device OCR)',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Extracts merchant, amount, date, and category privately on your device.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x2210B981),
                  child: Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                ),
                title: const Text('Take Photo of Receipt'),
                subtitle: const Text('Use camera to scan paper bill'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x226366F1),
                  child: Icon(Icons.photo_library_rounded,
                      color: AppColors.secondary),
                ),
                title: const Text('Choose Receipt / Invoice Image'),
                subtitle: const Text('Select UPI screenshot or gallery image'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !context.mounted) return;

    final scanner = ReceiptScannerService();
    try {
      AppFeedback.showInfo(context, 'Scanning receipt...');
      final parsed = await scanner.captureAndScanReceipt(source: source);
      if (!context.mounted) return;
      if (parsed == null) return;

      if (parsed.rawText.trim().isEmpty) {
        AppFeedback.showInfo(
          context,
          'No readable text detected — you can enter details manually.',
        );
      }

      await AddEditTransactionDialog.show(context, parsedReceipt: parsed);
    } catch (e) {
      if (context.mounted) {
        AppFeedback.showError(context, 'Could not scan receipt: $e');
      }
    }
  }
}
