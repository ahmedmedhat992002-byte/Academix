import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/import/csv_import.dart';
import '../../core/logging/app_logger.dart';

/// Picks a CSV file, previews parsed rows and every validation error, and
/// only calls [onConfirm] after the user confirms an error-free preview.
///
/// Excel workbooks (.xlsx) are not parsed: there is no Excel package in the
/// current dependencies, so the dialog tells the user to save as CSV.
Future<void> showCsvImportDialog<T>({
  required BuildContext context,
  required bool arabic,
  required String title,
  required String formatHint,
  required CsvImportPreview<T> Function(String source) parse,
  required String Function(T row) describeRow,
  required Future<void> Function(List<T> rows) onConfirm,
}) async {
  CsvImportPreview<T>? preview;
  String? fileName;
  String? pickError;
  var busy = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: SizedBox(
          width: 560,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatHint,
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
              const SizedBox(height: 8),
              Text(
                arabic
                    ? 'ملفات Excel ‏(.xlsx) غير مدعومة حاليًا؛ احفظ الملف بصيغة CSV أولًا.'
                    : 'Excel (.xlsx) files are not supported yet; save the file as CSV first.',
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        setState(() {
                          busy = true;
                          pickError = null;
                        });
                        try {
                          final files = await FilePicker.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['csv', 'txt'],
                          );
                          if (files.isEmpty) return;
                          final file = files.first;
                          final bytes = await file.xFile.readAsBytes();
                          if (bytes.length > 5 * 1024 * 1024) {
                            throw const FormatException(
                              'CSV file is larger than 5 MB.',
                            );
                          }
                          final source = utf8.decode(bytes);
                          setState(() {
                            fileName = file.name;
                            preview = parse(source);
                          });
                        } catch (error, stack) {
                          AppLogger.warning('csvImport.pick', error, stack);
                          setState(() => pickError = error.toString());
                        } finally {
                          if (ctx.mounted) setState(() => busy = false);
                        }
                      },
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(arabic ? 'اختيار ملف CSV' : 'Choose CSV file'),
              ),
              if (fileName != null) ...[
                const SizedBox(height: 8),
                Text(
                  fileName!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (pickError != null) ...[
                const SizedBox(height: 8),
                Text(
                  pickError!,
                  style: TextStyle(
                    color: Theme.of(ctx).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ],
              if (preview != null) ...[
                const SizedBox(height: 12),
                Text(
                  arabic
                      ? 'معاينة قبل الحفظ: ${preview!.rows.length} صف صالح، ${preview!.errors.length} خطأ'
                      : 'Preview before saving: ${preview!.rows.length} valid row(s), ${preview!.errors.length} error(s)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (preview!.errors.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final error in preview!.errors.take(30))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $error',
                        style: TextStyle(
                          color: Theme.of(ctx).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  if (preview!.errors.length > 30)
                    Text(
                      arabic
                          ? '… و${preview!.errors.length - 30} خطأ إضافي'
                          : '… and ${preview!.errors.length - 30} more error(s)',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
                if (preview!.rows.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final row in preview!.rows.take(10))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${describeRow(row)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  if (preview!.rows.length > 10)
                    Text(
                      arabic
                          ? '… و${preview!.rows.length - 10} صف إضافي'
                          : '… and ${preview!.rows.length - 10} more row(s)',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(ctx),
            child: Text(arabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: busy || preview == null || !preview!.canImport
                ? null
                : () async {
                    setState(() => busy = true);
                    try {
                      await onConfirm(preview!.rows);
                      if (ctx.mounted) Navigator.pop(ctx);
                    } catch (error, stack) {
                      AppLogger.error('csvImport.confirm', error, stack);
                      if (ctx.mounted) {
                        setState(() {
                          busy = false;
                          pickError = error.toString();
                        });
                      }
                    }
                  },
            child: Text(arabic ? 'حفظ الاستيراد' : 'Save import'),
          ),
        ],
      ),
    ),
  );
}

/// Saves generated CSV text through the platform save dialog.
Future<bool> saveCsvFile({
  required String fileName,
  required String csv,
}) async {
  final uri = await FilePicker.saveFile(
    fileName: fileName,
    bytes: utf8.encode(csv),
    mimeType: 'text/csv',
  );
  return uri != null;
}
