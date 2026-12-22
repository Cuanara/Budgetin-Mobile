import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/add_category_input.dart';
import '../../domain/entities/budget_category.dart';

const _quickPercents = [5, 10, 15, 20];

/// Return null kalau ditutup tanpa simpan.
Future<AddCategoryInput?> showAddCategoryDialog(
  BuildContext context, {
  required int income,
  required List<BudgetCategory> categories,
}) {
  return showDialog<AddCategoryInput>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => AddCategoryDialog(income: income, categories: categories),
  );
}

class AddCategoryDialog extends StatefulWidget {
  const AddCategoryDialog({
    super.key,
    required this.income,
    required this.categories,
  });

  final int income;
  final List<BudgetCategory> categories;

  @override
  State<AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<AddCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _percentC = TextEditingController();

  String? _sourceId;
  bool _pickerOpen = false;
  bool _sourceError = false;

  int get _percent => int.tryParse(_percentC.text) ?? 0;

  int _rp(int pct) => widget.income * pct ~/ 100;

  int get _totalPercent =>
      widget.categories.fold<int>(0, (s, c) => s + c.percent);

  /// Jatah yang belum dibagikan.
  int get _availablePercent {
    final remaining = 100 - _totalPercent;
    return remaining < 0 ? 0 : remaining;
  }

  /// Jatah yang harus dipotong dari kategori lain (0 kalau masih cukup).
  int get _take {
    final value = _percent - _availablePercent;
    return value < 0 ? 0 : value;
  }

  /// Sumber hanya diperlukan kalau jatah yang tersisa tidak cukup.
  bool get _needsSource => _take > 0;

  /// Urutan dropdown: terbalik dari daftar di halaman (sesuai desain).
  List<BudgetCategory> get _choices => widget.categories.reversed.toList();

  bool _canTake(BudgetCategory c) => c.percent >= (_take < 1 ? 1 : _take);

  BudgetCategory? get _source {
    for (final c in widget.categories) {
      if (c.id == _sourceId) return c;
    }
    return null;
  }

  /// Pertahankan pilihan kalau masih valid, kalau tidak pilih yang pertama valid.
  void _syncSource() {
    _sourceError = false;

    // Kalau jatah yang belum dibagikan cukup, tidak perlu memilih sumber.
    if (!_needsSource) {
      _sourceId = null;
      _pickerOpen = false;
      return;
    }

    final current = _source;
    if (current != null && _canTake(current)) return;

    _sourceId = null;

    for (final category in _choices) {
      if (_canTake(category)) {
        // _sourceId menyimpan ID alokasi.
        _sourceId = category.id;
        break;
      }
    }
  }

  @override
  void dispose() {
    _nameC.dispose();
    _percentC.dispose();
    super.dispose();
  }

  void _setPercent(int value) {
    _percentC.text = '$value';
    _percentC.selection = TextSelection.collapsed(
      offset: _percentC.text.length,
    );
    setState(_syncSource);
  }

  void _submit() {
    final valid = _formKey.currentState?.validate() ?? false;
    final needsSource = _needsSource;
    final source = needsSource ? _source : null;

    setState(() {
      _sourceError = needsSource && source == null;
    });

    if (!valid || (needsSource && source == null)) return;

    Navigator.of(context).pop(
      AddCategoryInput(
        name: _nameC.text.trim(),
        percent: _percent,

        // source_category_id adalah categoryId, bukan allocation id.
        takeFromId: source?.categoryId ?? '',

        // source_allocation_id adalah ID alokasi.
        sourceAllocationId: source?.id,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final src = _source;
    final nameLabel = _nameC.text.trim().isEmpty
        ? 'Kategori baru'
        : _nameC.text.trim();

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Tambah kategori',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: AppColors.fieldFill,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close, size: 16),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'Atur jatah budget untuk kategori baru.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),

                // Nama
                _Field(
                  label: 'Nama kategori',
                  required: true,
                  child: TextFormField(
                    controller: _nameC,
                    textCapitalization: TextCapitalization.sentences,
                    style: _inputStyle,
                    onChanged: (_) => setState(() {}),
                    decoration: _decoration(hint: 'Contoh: Hiburan'),
                    validator: (v) {
                      final n = v?.trim() ?? '';
                      if (n.isEmpty) return 'Wajib diisi';
                      final dup = widget.categories.any(
                        (c) => c.name.toLowerCase() == n.toLowerCase(),
                      );
                      return dup ? 'Nama sudah dipakai' : null;
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Jatah
                const Text(
                  'Jatah budget bulan ini',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Berapa persen pemasukanmu yang ingin dijatahkan untuk kategori ini?',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 92,
                      child: TextFormField(
                        controller: _percentC,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                        onChanged: (_) => setState(_syncSource),
                        decoration: _decoration(hint: '0', suffixText: '%'),
                        validator: (_) {
                          if (_percent < 1) return 'Min 1%';
                          if (_percent > 100) return 'Maks 100%';
                          if (_needsSource &&
                              !widget.categories.any(_canTake)) {
                            return 'Jatah sumber tidak cukup';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '= ${Formatter.rupiah(_rp(_percent), dot: true)} dari pemasukan ${Formatter.rupiah(widget.income, dot: true)}',
                          style: const TextStyle(
                            fontSize: 10,
                            height: 1.4,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text(
                      'Pilih\ncepat',
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    for (final q in _quickPercents) ...[
                      Expanded(
                        child: _QuickChip(
                          label: '$q%',
                          selected: _percent == q,
                          onTap: () => _setPercent(q),
                        ),
                      ),
                      if (q != _quickPercents.last) const SizedBox(width: 6),
                    ],
                  ],
                ),
                const SizedBox(height: 14),

                // Info jatah (hanya muncul kalau persen sudah diisi)
                if (_percent > 0) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.fieldFill,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _needsSource
                          ? 'Jatah yang belum dibagikan hanya $_availablePercent%, '
                                'jadi $_take% akan dikurangi dari kategori yang kamu pilih.'
                          : 'Masih ada jatah $_availablePercent% yang belum dibagikan. '
                                'Kategori ini memakai $_percent% dari jatah tersebut.',
                      style: const TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Ambil dari: satu blok saja, selalu tampil.
                // Wajib dipilih hanya kalau jatah yang belum dibagikan kurang.
                const Text(
                  'Total jatah semua kategori harus 100%, jadi jatah kategori baru akan dikurangi dari kategori yang kamu pilih.',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                _buildPicker(src),
                if (_sourceError)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Pilih kategori sumber jatah',
                      style: TextStyle(fontSize: 9, color: AppColors.expense),
                    ),
                  ),

                // Ringkasan (hanya kalau ada kategori yang dipotong)
                if (_needsSource && src != null) ...[
                  const SizedBox(height: 12),
                  _Summary(
                    sourceName: src.name,
                    before: src.percent,
                    after: src.percent - _take,
                    afterRp: _rp(src.percent - _take),
                    newName: nameLabel,
                    newPercent: _percent,
                    newRp: _rp(_percent),
                    total: (_totalPercent + _percent).clamp(0, 100),
                  ),
                ],
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(
                              color: AppColors.inputBorder,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Batal',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Simpan kategori',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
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
      ),
    );
  }

  Widget _buildPicker(BudgetCategory? src) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _pickerOpen = !_pickerOpen),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.fieldFill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _sourceError ? AppColors.expense : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    src == null
                        ? 'Pilih kategori'
                        : '${src.name} - jatah ${src.percent}%',
                    style: src == null
                        ? const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          )
                        : _inputStyle,
                  ),
                ),
                Icon(
                  _pickerOpen
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _pickerOpen
              ? Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: Column(
                    children: [
                      for (final c in _choices)
                        _SourceRow(
                          category: c,
                          enabled: _canTake(c),
                          selected: c.id == _sourceId,
                          take: _take,
                          income: widget.income,
                          onTap: () => setState(() {
                            _sourceId = c.id;
                            _sourceError = false;
                            _pickerOpen = false;
                          }),
                        ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.category,
    required this.enabled,
    required this.selected,
    required this.take,
    required this.income,
    required this.onTap,
  });

  final BudgetCategory category;
  final bool enabled;
  final bool selected;

  /// Jatah yang akan dipotong dari kategori sumber.
  final int take;
  final int income;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final after = category.percent - take;
    final initial = category.name.isEmpty
        ? '?'
        : category.name[0].toUpperCase();

    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: selected ? AppColors.unreadBg : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Jatah sekarang ${category.percent}%',
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (take > 0 && enabled)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${category.percent}% → $after%',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        after == 0
                            ? 'habis'
                            : 'sisa ${Formatter.rupiah(income * after ~/ 100, dot: true)}',
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.sourceName,
    required this.before,
    required this.after,
    required this.afterRp,
    required this.newName,
    required this.newPercent,
    required this.newRp,
    required this.total,
  });

  final String sourceName;
  final int before;
  final int after;
  final int afterRp;
  final String newName;
  final int newPercent;
  final int newRp;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Setelah disimpan',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          _line(
            Text(sourceName, style: _lineStyle),
            '$before% → $after% · ${Formatter.rupiah(afterRp, dot: true)}',
          ),
          const SizedBox(height: 4),
          _line(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    newName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _lineStyle,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Baru',
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            '$newPercent% · ${Formatter.rupiah(newRp, dot: true)}',
          ),
          const Divider(height: 14, color: AppColors.inputBorder),
          _line(
            const Text(
              'Total jatah',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            '$total%',
            bold: true,
          ),
        ],
      ),
    );
  }

  static const _lineStyle = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  Widget _line(Widget left, String right, {bool bold = false}) {
    return Row(
      children: [
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: left),
        ),
        const SizedBox(width: 8),
        Text(
          right,
          style: TextStyle(
            fontSize: 11,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.inputBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.required = false,
  });

  final String label;
  final bool required;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            children: [
              if (required)
                const TextSpan(
                  text: '*',
                  style: TextStyle(color: AppColors.expense),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        child,
      ],
    );
  }
}

const _inputStyle = TextStyle(fontSize: 12, color: AppColors.textPrimary);

InputDecoration _decoration({String? hint, String? suffixText}) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color),
  );

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
    suffixText: suffixText,
    suffixStyle: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: AppColors.textSecondary,
    ),
    errorStyle: const TextStyle(
      fontSize: 9,
      height: 1.2,
      color: AppColors.expense,
    ),
    filled: true,
    fillColor: AppColors.fieldFill,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: border(Colors.transparent),
    enabledBorder: border(Colors.transparent),
    focusedBorder: border(AppColors.primary),
    errorBorder: border(AppColors.expense),
    focusedErrorBorder: border(AppColors.expense),
  );
}
