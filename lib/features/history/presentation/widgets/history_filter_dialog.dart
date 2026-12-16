import 'package:budgetin_mobile/core/utils/app_date_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class HistoryFilterResult {
  const HistoryFilterResult({this.from, this.to, this.category});

  final DateTime? from;
  final DateTime? to;
  final String? category;
}

/// Null kalau ditutup tanpa menerapkan.
Future<HistoryFilterResult?> showHistoryFilterDialog(
  BuildContext context, {
  required List<String> categories,
  DateTime? from,
  DateTime? to,
  String? category,
}) {
  return showDialog<HistoryFilterResult>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _FilterDialog(
      categories: categories,
      from: from,
      to: to,
      category: category,
    ),
  );
}

class _FilterDialog extends StatefulWidget {
  const _FilterDialog({
    required this.categories,
    this.from,
    this.to,
    this.category,
  });

  final List<String> categories;
  final DateTime? from;
  final DateTime? to;
  final String? category;

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  late DateTime? _from = widget.from;
  late DateTime? _to = widget.to;
  late String? _category = widget.category;
  String? _error;

  Future<void> _pick(bool isFrom) async {
    final picked = await showAppDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _to) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null || !mounted) return;

    final selectedDate = DateTime(picked.year, picked.month, picked.day);

    setState(() {
      if (isFrom) {
        _from = selectedDate;
      } else {
        _to = selectedDate;
      }

      _error = null;
    });
  }

  void _apply() {
    if (_from != null && _to != null && _from!.isAfter(_to!)) {
      setState(() => _error = 'Tanggal awal tidak boleh setelah tanggal akhir');
      return;
    }
    Navigator.of(context)
        .pop(HistoryFilterResult(from: _from, to: _to, category: _category));
  }

  @override
  Widget build(BuildContext context) {
    // Kategori yang sedang dipilih tetap ada di daftar
    final cats = {
      ...widget.categories,
      if (_category != null) _category!,
    }.toList();

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Filter',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              const _Label('Dari tanggal'),
              _DateField(value: _from, onTap: () => _pick(true)),
              const SizedBox(height: 12),
              const _Label('Sampai tanggal'),
              _DateField(value: _to, onTap: () => _pick(false)),
              const SizedBox(height: 12),
              const _Label('Kategori'),
              DropdownButtonFormField<String?>(
                value: _category,
                isExpanded: true,
                borderRadius: BorderRadius.circular(10),
                dropdownColor: Colors.white,
                icon: const Icon(Icons.keyboard_arrow_down, size: 18),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.fieldFill,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Semua kategori'),
                  ),
                  for (final c in cats)
                    DropdownMenuItem<String?>(value: c, child: Text(c)),
                ],
                onChanged: (v) => setState(() => _category = v),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.expense,
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () => setState(() {
                          _from = null;
                          _to = null;
                          _category = null;
                          _error = null;
                        }),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.inputBorder),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Reset',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: _apply,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Terapkan',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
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

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      ),
    ),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({required this.value, required this.onTap});

  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.fieldFill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value == null ? 'DD/MM/YYYY' : formatAppDate(value!),
                style: TextStyle(
                  fontSize: 12,
                  color: value == null
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}
