import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:budgetin_mobile/core/utils/app_date_picker.dart';
import 'package:dio/dio.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_toast.dart';

class HistoryExportButton extends StatefulWidget {
  const HistoryExportButton({super.key, required this.dio});

  final Dio dio;

  @override
  State<HistoryExportButton> createState() => _HistoryExportButtonState();
}

class _HistoryExportButtonState extends State<HistoryExportButton> {
  static const String _excelMimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  bool _isDownloading = false;

  Future<DateTimeRange?> _pickPeriod() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDayOfMonth = DateTime(now.year, now.month, 1);

    return showAppDateRangePicker(
      context: context,
      firstDate: DateTime(2000, 1, 1),
      lastDate: today,
      initialStart: firstDayOfMonth.isAfter(today) ? today : firstDayOfMonth,
      initialEnd: today,
    );
  }

  String _safeFileName(String raw, {String fallback = 'riwayat_transaksi'}) {
    final cleaned = raw
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    return cleaned.isEmpty ? fallback : cleaned;
  }

  Future<String> _saveExcelToDownloads({
    required List<int> bytes,
    required String fileName,
  }) async {
    final cleanName = _safeFileName(fileName);

    if (Platform.isAndroid) {
      final mediaStore = MediaStore();

      final sdkInt = await mediaStore.getPlatformSDKInt();
      if (sdkInt <= 28) {
        final status = await Permission.storage.request();
        if (!status.isGranted) {
          throw const FileSystemException('Izin penyimpanan ditolak');
        }
      }

      final tmpDir = await getTemporaryDirectory();
      final exportDir = Directory('${tmpDir.path}/export');
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      final tmpFile = File('${exportDir.path}/$cleanName.xlsx');
      await tmpFile.writeAsBytes(bytes, flush: true);

      final info = await mediaStore.saveFile(
        tempFilePath: tmpFile.path,
        dirType: DirType.download,
        dirName: DirName.download,
        relativePath: FilePath.root,
      );

      if (info == null) {
        throw const FileSystemException('Gagal menyimpan file ke Download');
      }

      return 'File Excel tersimpan di folder Download';
    }

    await FileSaver.instance.saveFile(
      name: cleanName,
      bytes: Uint8List.fromList(bytes),
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );

    return 'File Excel berhasil disimpan';
  }

  Future<void> _pickPeriodAndDownload() async {
    if (_isDownloading) return;

    final period = await _pickPeriod();

    if (!mounted || period == null) return;

    setState(() => _isDownloading = true);

    final startDate = _formatApiDate(period.start);
    final endDate = _formatApiDate(period.end);

    try {
      final response = await widget.dio.get<List<int>>(
        ApiEndpoint.financialReportExport,
        queryParameters: {'start_date': startDate, 'end_date': endDate},
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': _excelMimeType},
        ),
      );

      final responseBytes = response.data;

      if (responseBytes == null || responseBytes.isEmpty) {
        throw const FormatException('File Excel yang diterima kosong.');
      }

      final fileName = 'Keuangan-$startDate-sampai-$endDate';
      final message = await _saveExcelToDownloads(
        bytes: responseBytes,
        fileName: fileName,
      );

      if (!mounted) return;

      AppToast.success(message);
    } on DioException catch (error) {
      if (!mounted) return;

      AppToast.error(_getDioErrorMessage(error));
    } catch (_) {
      if (!mounted) return;

      AppToast.error('Gagal menyimpan file Excel. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  String _formatApiDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  String _getDioErrorMessage(DioException error) {
    dynamic responseData = error.response?.data;

    if (responseData is List<int>) {
      try {
        responseData = jsonDecode(
          utf8.decode(responseData, allowMalformed: true),
        );
      } catch (_) {
        // Respons mungkin bukan JSON.
      }
    } else if (responseData is String) {
      try {
        responseData = jsonDecode(responseData);
      } catch (_) {
        // Respons mungkin teks biasa.
      }
    }

    if (responseData is Map) {
      final message = responseData['message'] ?? responseData['error'];

      if (message != null && message.toString().trim().isNotEmpty) {
        return message.toString();
      }
    }

    final statusCode = error.response?.statusCode;

    if (statusCode == 401) {
      return 'Sesi login berakhir. Silakan login kembali.';
    }

    if (statusCode == 422) {
      return 'Periode tanggal tidak valid.';
    }

    if (statusCode == 429) {
      return 'Terlalu banyak permintaan. Coba lagi nanti.';
    }

    return 'Gagal mengunduh Excel'
        '${statusCode == null ? '.' : ' (HTTP $statusCode).'}';
  }

  @override
  Widget build(BuildContext context) {
    // Ukuran disamakan dengan tag "n transaksi".
    return Material(
      color: AppColors.fieldFill,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _isDownloading ? null : _pickPeriodAndDownload,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.inputBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isDownloading)
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.6,
                    color: AppColors.primary,
                  ),
                )
              else
                const Icon(
                  Icons.file_download_outlined,
                  size: 13,
                  color: AppColors.primary,
                ),
              const SizedBox(width: 6),
              Text(
                _isDownloading
                    ? 'Menyiapkan Excel...'
                    : 'Unduh Riwayat Transaksi',
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}