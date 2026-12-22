import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wishlist.dart';
import '../../domain/entities/wishlist_input.dart';

const _minDelayDays = 7;
const _maxDelayDays = 365;

/// Menghasilkan null kalau dialog ditutup tanpa menyimpan.
Future<WishlistInput?> showWishlistFormDialog(BuildContext context) {
  return showDialog<WishlistInput>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => const WishlistFormDialog(),
  );
}

enum _DelayChoice { d14, d7, custom }

class WishlistFormDialog extends StatefulWidget {
  const WishlistFormDialog({super.key});

  @override
  State<WishlistFormDialog> createState() => _WishlistFormDialogState();
}

class _WishlistFormDialogState extends State<WishlistFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _linkC = TextEditingController();
  final _targetC = TextEditingController();
  final _customDaysC = TextEditingController(text: '$_minDelayDays');

  // Barang dipilih secara default, sesuai tampilan referensi.
  WishlistCategory? _category = WishlistCategory.values.first;
  bool _isCategoryExpanded = false;

  final _categoryLink = LayerLink();
  final _categoryOverlay = OverlayPortalController();

  _DelayChoice _choice = _DelayChoice.d14;
  int _custom = _minDelayDays;

  bool get _isGoodsCategory => _category == WishlistCategory.goods;

  int get _targetValue =>
      int.tryParse(_targetC.text.replaceAll('.', '')) ?? 0;

  int get _delayDays {
    if (_choice == _DelayChoice.d14) return 14;
    if (_choice == _DelayChoice.d7) return 7;
    return _custom;
  }

  bool get _customInvalid =>
      _choice == _DelayChoice.custom && _custom < _minDelayDays;

  void _setCustomDays(int value) {
    final clamped = value < 0
        ? 0
        : (value > _maxDelayDays ? _maxDelayDays : value);
    final text = clamped == 0 ? '' : '$clamped';

    setState(() {
      _custom = clamped;
      if (_customDaysC.text != text) {
        _customDaysC.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    });
  }

  void _onCustomTextChanged(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      setState(() => _custom = 0);
      return;
    }

    var parsed = int.tryParse(digits) ?? 0;
    if (parsed > _maxDelayDays) {
      parsed = _maxDelayDays;
      final cappedText = '$parsed';
      _customDaysC.value = TextEditingValue(
        text: cappedText,
        selection: TextSelection.collapsed(offset: cappedText.length),
      );
    }

    setState(() => _custom = parsed);
  }

  String? _normalizeOrNull(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (RegExp(r'^https?://', caseSensitive: false).hasMatch(trimmed)) {
      return trimmed;
    }
    return 'https://$trimmed';
  }

  bool _isValidUrl(String raw) {
    final normalized = _normalizeOrNull(raw);
    if (normalized == null) return false;
    final uri = Uri.tryParse(normalized);
    return uri != null &&
        uri.host.isNotEmpty &&
        (uri.scheme == 'http' || uri.scheme == 'https');
  }

  void _openCategory() {
    _categoryOverlay.show();
    setState(() => _isCategoryExpanded = true);
  }

  void _closeCategory() {
    if (_categoryOverlay.isShowing) _categoryOverlay.hide();
    setState(() => _isCategoryExpanded = false);
  }

  @override
  void dispose() {
    _nameC.dispose();
    _linkC.dispose();
    _targetC.dispose();
    _customDaysC.dispose();
    super.dispose();
  }

  void _submit() {
    final valid = _formKey.currentState?.validate() ?? false;
    final category = _category;

    if (!valid || _customInvalid || category == null) {
      if (_customInvalid) setState(() {});
      return;
    }

    final normalizedLink = _normalizeOrNull(_linkC.text);
    if (category == WishlistCategory.goods && normalizedLink == null) return;

    Navigator.of(context).pop(
      WishlistInput(
        name: _nameC.text.trim(),
        link: normalizedLink,
        targetAmount: _targetValue,
        category: category,
        delayDays: _delayDays,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final linkRequired = _isGoodsCategory;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Tambah wishlist',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),

                _Field(
                  label: 'Nama Wishlist',
                  required: true,
                  child: TextFormField(
                    controller: _nameC,
                    textCapitalization: TextCapitalization.sentences,
                    style: _inputStyle,
                    decoration: _decoration(
                      hint: 'Contoh: Sepatu lari',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Wajib diisi';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),

                _Field(
                  label: linkRequired
                      ? 'Link pembelian'
                      : 'Link pembelian ( Opsional )',
                  required: linkRequired,
                  child: TextFormField(
                    controller: _linkC,
                    keyboardType: TextInputType.url,
                    style: _inputStyle,
                    decoration: _decoration(
                      hint: 'tokopedia.com/...',
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        if (linkRequired) {
                          return 'Link pembelian wajib diisi untuk kategori Barang';
                        }
                        return null;
                      }
                      if (!_isValidUrl(trimmed)) {
                        return 'Link pembelian tidak valid';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),

                _Field(
                  label: 'Target Budget',
                  required: true,
                  child: TextFormField(
                    controller: _targetC,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_ThousandsFormatter()],
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    decoration: _decoration(
                      hint: '0',
                      prefix: const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: Text(
                          'Rp',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    validator: (_) {
                      if (_targetValue <= 0) {
                        return 'Target wajib diisi';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),

                _Field(
                  label: 'Kategori Wishlist',
                  required: true,
                  child: _buildCategoryField(),
                ),
                const SizedBox(height: 12),

                _Field(
                  label: 'Masa tunda',
                  child: _buildDelay(),
                ),
                if (_customInvalid) ...[
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 14,
                        color: AppColors.expense,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Masa Tunda minimal $_minDelayDays Hari!',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.expense,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),

                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50),
                      ),
                    ),
                    child: const Text(
                      'Simpan wishlist',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Wishlist disimpan dulu. Notifikasi baru muncul saat masa tunda berakhir.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Dropdown kategori: daftar melayang di atas isi dialog (overlay).
  Widget _buildCategoryField() {
    return FormField<WishlistCategory>(
      initialValue: _category,
      validator: (value) {
        if (value == null) return 'Wajib dipilih';
        return null;
      },
      builder: (field) {
        final selectedCategory = field.value;
        final categories = WishlistCategory.values;

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CompositedTransformTarget(
                  link: _categoryLink,
                  child: OverlayPortal(
                    controller: _categoryOverlay,
                    overlayChildBuilder: (_) => Stack(
                      children: [
                        // Ketuk di luar daftar = tutup
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: _closeCategory,
                          ),
                        ),
                        CompositedTransformFollower(
                          link: _categoryLink,
                          showWhenUnlinked: false,
                          targetAnchor: Alignment.bottomLeft,
                          followerAnchor: Alignment.topLeft,
                          offset: const Offset(0, 5),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: SizedBox(
                              width: width,
                              child: Material(
                                color: Colors.white,
                                elevation: 4,
                                shadowColor: Colors.black26,
                                borderRadius: BorderRadius.circular(11),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: const Color(0xFFE7EAE7),
                                    ),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (var i = 0;
                                          i < categories.length;
                                          i++)
                                        Padding(
                                          padding: EdgeInsets.only(
                                            bottom: i == categories.length - 1
                                                ? 0
                                                : 2,
                                          ),
                                          child: _CategoryOption(
                                            label: categories[i].label,
                                            selected: selectedCategory ==
                                                categories[i],
                                            onTap: () {
                                              final c = categories[i];
                                              field.didChange(c);
                                              setState(() => _category = c);
                                              _closeCategory();
                                            },
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _isCategoryExpanded
                            ? _closeCategory()
                            : _openCategory(),
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F8F3),
                            border: Border.all(
                              color: field.hasError
                                  ? AppColors.expense
                                  : const Color(0xFFDDEAE0),
                            ),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selectedCategory?.label ?? 'Pilih kategori',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: selectedCategory == null
                                        ? AppColors.textSecondary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Icon(
                                _isCategoryExpanded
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
                ),
                if (field.hasError) ...[
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                      field.errorText ?? 'Wajib dipilih',
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.expense,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDelay() {
    return Row(
      children: [
        Expanded(
          child: _DelayChip(
            label: '14 hari',
            selected: _choice == _DelayChoice.d14,
            onTap: () {
              setState(() => _choice = _DelayChoice.d14);
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _DelayChip(
            label: '7 hari',
            selected: _choice == _DelayChoice.d7,
            onTap: () {
              setState(() => _choice = _DelayChoice.d7);
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _choice == _DelayChoice.custom
              ? _CustomDelayInput(
                  controller: _customDaysC,
                  invalid: _customInvalid,
                  onChanged: _onCustomTextChanged,
                  onMinus: () => _setCustomDays(
                    (_custom > 0 ? _custom : _minDelayDays) - 1,
                  ),
                  onPlus: () => _setCustomDays(
                    (_custom > 0 ? _custom : _minDelayDays - 1) + 1,
                  ),
                )
              : _DelayChip(
                  label: 'Lainnya',
                  selected: false,
                  onTap: () {
                    final initial = _custom >= _minDelayDays
                        ? _custom
                        : _minDelayDays;
                    _choice = _DelayChoice.custom;
                    _setCustomDays(initial);
                  },
                ),
        ),
      ],
    );
  }
}

const _inputStyle = TextStyle(
  fontSize: 12,
  color: AppColors.textPrimary,
);

InputDecoration _decoration({
  String? hint,
  Widget? prefix,
}) {
  OutlineInputBorder border(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color),
    );
  }

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(
      fontSize: 12,
      color: AppColors.textSecondary,
    ),
    prefix: prefix,
    errorStyle: const TextStyle(
      fontSize: 9,
      height: 1.2,
      color: AppColors.expense,
    ),
    filled: true,
    fillColor: AppColors.fieldFill,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 12,
    ),
    border: border(Colors.transparent),
    enabledBorder: border(Colors.transparent),
    focusedBorder: border(AppColors.primary),
    errorBorder: border(AppColors.expense),
    focusedErrorBorder: border(AppColors.expense),
  );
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

class _CategoryOption extends StatelessWidget {
  const _CategoryOption({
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
          height: 28,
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

class _DelayChip extends StatelessWidget {
  const _DelayChip({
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
        height: 34,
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
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _CustomDelayInput extends StatelessWidget {
  const _CustomDelayInput({
    required this.controller,
    required this.invalid,
    required this.onChanged,
    required this.onMinus,
    required this.onPlus,
  });

  final TextEditingController controller;
  final bool invalid;
  final ValueChanged<String> onChanged;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
        border: invalid
            ? Border.all(color: AppColors.expense, width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onMinus,
            customBorder: const CircleBorder(),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(
                Icons.remove,
                size: 12,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 24,
                  child: TextField(
                    controller: controller,
                    maxLines: 1,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    textAlign: TextAlign.right,
                    onChanged: onChanged,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: '7',
                      hintStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Hari',
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: onPlus,
            customBorder: const CircleBorder(),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(
                Icons.add,
                size: 12,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _groupThousands(int value) {
  return value.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
      );
}

class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }

    if (digits.length > 12) {
      digits = digits.substring(0, 12);
    }

    final text = _groupThousands(int.parse(digits));

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: text.length,
      ),
    );
  }
}