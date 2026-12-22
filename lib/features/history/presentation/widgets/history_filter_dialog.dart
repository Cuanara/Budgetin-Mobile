import 'package:budgetin_mobile/core/utils/app_date_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class HistoryFilterResult {
  const HistoryFilterResult({
    this.from,
    this.to,
    this.category,
  });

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

    final selectedDate = DateTime(
      picked.year,
      picked.month,
      picked.day,
    );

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
      setState(() {
        _error = 'Tanggal awal tidak boleh setelah tanggal akhir';
      });
      return;
    }

    Navigator.of(context).pop(
      HistoryFilterResult(
        from: _from,
        to: _to,
        category: _category,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Kategori yang sedang dipilih tetap tersedia di daftar.
    final categories = {
      ...widget.categories,
      if (_category != null) _category!,
    }.toList();

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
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
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              const _Label('Dari tanggal'),
              _DateField(
                value: _from,
                onTap: () => _pick(true),
              ),
              const SizedBox(height: 12),
              const _Label('Sampai tanggal'),
              _DateField(
                value: _to,
                onTap: () => _pick(false),
              ),
              const SizedBox(height: 12),
              const _Label('Kategori'),
              _HistoryCategorySelect(
                value: _category,
                categories: categories,
                onChanged: (value) {
                  setState(() => _category = value);
                },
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
                        onPressed: () {
                          setState(() {
                            _from = null;
                            _to = null;
                            _category = null;
                            _error = null;
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(
                            color: AppColors.inputBorder,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14
                          ),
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
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14
                          ),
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

class _HistoryCategorySelect extends StatefulWidget {
  const _HistoryCategorySelect({
    required this.value,
    required this.categories,
    required this.onChanged,
  });

  final String? value;
  final List<String> categories;
  final ValueChanged<String?> onChanged;

  @override
  State<_HistoryCategorySelect> createState() =>
      _HistoryCategorySelectState();
}

class _HistoryCategorySelectState extends State<_HistoryCategorySelect> {
  final _portal = OverlayPortalController();
  final _link = LayerLink();

  bool _open = false;

  String get _selectedLabel {
    final value = widget.value;

    if (value == null || value.isEmpty) {
      return 'Semua kategori';
    }

    return value;
  }

  void _toggle() {
    if (_open) {
      _close();
      return;
    }

    _portal.show();
    setState(() => _open = true);
  }

  void _close() {
    if (_portal.isShowing) {
      _portal.hide();
    }

    if (mounted) {
      setState(() => _open = false);
    }
  }

  void _select(String? value) {
    _close();
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return CompositedTransformTarget(
          link: _link,
          child: OverlayPortal(
            controller: _portal,
            overlayChildBuilder: (_) => _buildMenu(width),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _toggle,
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F8F3),
                    border: Border.all(
                      color: const Color(0xFFDDEAE0),
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _selectedLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        _open
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 19,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenu(double width) {
    final options = <String?>[
      null,
      ...widget.categories,
    ];

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _close,
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: const Offset(0, 5),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: Material(
                color: Colors.white,
                elevation: 8,
                shadowColor: const Color(0x33000000),
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: const Color(0xFFE7EAE7),
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < options.length; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == options.length - 1 ? 0 : 2,
                              ),
                              child: _HistoryCategoryOption(
                                label: options[i] ?? 'Semua kategori',
                                selected: options[i] == widget.value,
                                onTap: () => _select(options[i]),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HistoryCategoryOption extends StatelessWidget {
  const _HistoryCategoryOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          height: 32,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFFE7F4E8)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected
                  ? const Color(0xFF164D39)
                  : const Color(0xFF777777),
            ),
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
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.value,
    required this.onTap,
  });

  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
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