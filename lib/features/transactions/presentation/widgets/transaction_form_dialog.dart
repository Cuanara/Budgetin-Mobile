import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/transaction_input.dart';

const _quickAmounts = [10000, 20000, 50000, 100000];

/// Nama wallet yang memicu dropdown "Kategori Tabungan".
const _savingsWalletName = 'Tabungan';

/// Buka popup form. Return null kalau ditutup tanpa simpan.
Future<TransactionInput?> showTransactionFormDialog(
  BuildContext context, {
  required List<FormOption> wallets, // Budget Bulanan, Tabungan
  required List<FormOption> savingsGoals, // Dana Darurat, dst.
  required String incomeCategoryId, // category_id pemasukan
  required String
  budgetExpenseCategoryId, // category_id pengeluaran dari Budget Bulanan
  required String
  savingsExpenseCategoryId, // category_id pengeluaran dari Tabungan
  TransactionKind initialKind = TransactionKind.income,
}) {
  return showGeneralDialog<TransactionInput>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, __, ___) => TransactionFormDialog(
      initialKind: initialKind,
      wallets: wallets,
      savingsGoals: savingsGoals,
      incomeCategoryId: incomeCategoryId,
      budgetExpenseCategoryId: budgetExpenseCategoryId,
      savingsExpenseCategoryId: savingsExpenseCategoryId,
    ),
    transitionBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class TransactionFormDialog extends StatefulWidget {
  const TransactionFormDialog({
    super.key,
    required this.wallets,
    required this.savingsGoals,
    required this.incomeCategoryId,
    required this.budgetExpenseCategoryId,
    required this.savingsExpenseCategoryId,
    this.initialKind = TransactionKind.income,
  });

  final TransactionKind initialKind;
  final List<FormOption> wallets;
  final List<FormOption> savingsGoals;
  final String incomeCategoryId;
  final String budgetExpenseCategoryId;
  final String savingsExpenseCategoryId;

  @override
  State<TransactionFormDialog> createState() => _TransactionFormDialogState();
}

class _TransactionFormDialogState extends State<TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountC = TextEditingController();
  final _titleC = TextEditingController();
  final _dateC = TextEditingController();
  final _noteC = TextEditingController();

  late TransactionKind _kind = widget.initialKind;
  String? _walletId; // dropdown "Kategori" (Budget Bulanan / Tabungan)
  String? _savingsGoalId; // dropdown "Kategori Tabungan"
  DateTime? _date;

  bool get _isIncome => _kind == TransactionKind.income;

  String _nameOf(List<FormOption> list, String? id) {
    for (final o in list) {
      if (o.id == id) return o.name;
    }
    return '';
  }

  /// True kalau yang dipilih = Tabungan (pemasukan maupun pengeluaran).
  bool get _showSavings =>
      _nameOf(widget.wallets, _walletId) == _savingsWalletName;

  @override
  void dispose() {
    _amountC.dispose();
    _titleC.dispose();
    _dateC.dispose();
    _noteC.dispose();
    super.dispose();
  }

  void _setKind(TransactionKind kind) {
    if (kind == _kind) return;
    setState(() {
      _kind = kind;
      _walletId = null;
      _savingsGoalId = null;
    });
  }

  int get _amountValue => int.tryParse(_amountC.text.replaceAll('.', '')) ?? 0;

  /// Klik chip = nominal diganti sesuai angka chip (bukan ditambah).
  void _setQuick(int value) {
    final text = _groupThousands(value);
    _amountC.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _dateC.text =
          '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final walletName = _nameOf(widget.wallets, _walletId);
    final note = _noteC.text.trim();

    final String category;
    final String categoryId;
    if (_isIncome) {
      category = walletName;
      categoryId = widget.incomeCategoryId;
    } else if (_showSavings) {
      category = _nameOf(widget.savingsGoals, _savingsGoalId);
      categoryId = widget.savingsExpenseCategoryId;
    } else {
      category = walletName; // "Budget Bulanan"
      categoryId = widget.budgetExpenseCategoryId;
    }

    Navigator.of(context).pop(
      TransactionInput(
        kind: _kind,
        amount: _amountValue,
        title: _titleC.text.trim(),
        category: category,
        categoryId: categoryId,
        walletId: _walletId!,
        savingsGoalId: _showSavings ? _savingsGoalId : null,
        source: walletName,
        date: _date!,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                  'Catatan Transaksi',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _KindToggle(kind: _kind, onChanged: _setKind),
                const SizedBox(height: 12),

                // Nominal
                _Field(
                  label: 'Nominal Transaksi',
                  required: true,
                  child: TextFormField(
                    controller: _amountC,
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
                          'Rp.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    validator: (_) =>
                        _amountValue <= 0 ? 'Nominal wajib diisi' : null,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final q in _quickAmounts)
                      _QuickChip(
                        label: _groupThousands(q), // tanpa tanda "+"
                        selected: _amountValue == q,
                        onTap: () => _setQuick(q),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Nama transaksi
                _Field(
                  label: _isIncome ? 'Pemasukan' : 'Pengeluaran',
                  required: true,
                  child: TextFormField(
                    controller: _titleC,
                    textCapitalization: TextCapitalization.sentences,
                    style: _inputStyle,
                    decoration: _decoration(
                      hint: _isIncome ? 'Contoh: Gaji' : 'Contoh: Makan siang',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                ),
                const SizedBox(height: 12),

                // Kategori (+ Kategori Tabungan kalau pilih Tabungan)
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  alignment: Alignment.topCenter,
                  child: _buildDropdowns(),
                ),
                const SizedBox(height: 12),

                // Tanggal
                _Field(
                  label: 'Tanggal Transaksi',
                  required: true,
                  child: TextFormField(
                    controller: _dateC,
                    readOnly: true,
                    onTap: _pickDate,
                    style: _inputStyle,
                    decoration: _decoration(
                      hint: 'DD/MM/YYYY',
                      suffix: const Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Tanggal wajib diisi' : null,
                  ),
                ),
                const SizedBox(height: 12),

                // Catatan
                _Field(
                  label: 'Tambah Catatan ( Opsional )',
                  child: TextFormField(
                    controller: _noteC,
                    minLines: 3,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    style: _inputStyle,
                    decoration: _decoration(hint: 'Ketik Catatan disini'),
                  ),
                ),
                const SizedBox(height: 16),

                // Simpan
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.textPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Simpan Data Transaksi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Data otomatis memengaruhi saldo tabungan & persentase budget kamu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 9, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Pemasukan & pengeluaran sama: "Kategori" dulu,
  /// kalau Tabungan baru muncul "Kategori Tabungan" di sebelahnya.
  Widget _buildDropdowns() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _Field(
            label: 'Kategori',
            required: true,
            child: _dropdown(
              key: ValueKey('wallet-$_kind'),
              value: _walletId,
              items: widget.wallets,
              onChanged: (v) => setState(() {
                _walletId = v;
                _savingsGoalId = null;
              }),
            ),
          ),
        ),
        if (_showSavings) ...[
          const SizedBox(width: 8),
          Expanded(
            child: _Field(
              label: 'Kategori Tabungan',
              required: true,
              child: _dropdown(
                key: ValueKey('savings-goal-$_kind'),
                value: _savingsGoalId,
                items: widget.savingsGoals,
                onChanged: (v) => setState(() => _savingsGoalId = v),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Widget kecil
// ---------------------------------------------------------------------------

const _inputStyle = TextStyle(fontSize: 12, color: AppColors.textPrimary);

InputDecoration _decoration({String? hint, Widget? prefix, Widget? suffix}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
    prefix: prefix,
    suffixIcon: suffix,
    suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 20),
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

Widget _dropdown({
  required Key key,
  required String? value,
  required List<FormOption> items,
  required ValueChanged<String?> onChanged,
}) {
  return DropdownButtonFormField<String>(
    key: key,
    value: value,
    isExpanded: true,
    borderRadius: BorderRadius.circular(10),
    dropdownColor: Colors.white,
    icon: const Icon(
      Icons.keyboard_arrow_down,
      size: 18,
      color: AppColors.textPrimary,
    ),
    style: _inputStyle,
    decoration: _decoration(),
    hint: const Text(
      'Pilih',
      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
    ),
    items: [
      for (final o in items)
        DropdownMenuItem(
          value: o.id,
          child: Text(o.name, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onChanged,
    validator: (v) => v == null ? 'Wajib dipilih' : null,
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
              fontSize: 10,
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

class _KindToggle extends StatelessWidget {
  const _KindToggle({required this.kind, required this.onChanged});

  final TransactionKind kind;
  final ValueChanged<TransactionKind> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: _KindTab(
              label: 'Pemasukkan',
              icon: Icons.arrow_downward_rounded,
              selected: kind == TransactionKind.income,
              activeBg: AppColors.input,
              activeColor: AppColors.primary,
              onTap: () => onChanged(TransactionKind.income),
            ),
          ),
          Expanded(
            child: _KindTab(
              label: 'Pengeluaran',
              icon: Icons.arrow_upward_rounded,
              selected: kind == TransactionKind.expense,
              activeBg: AppColors.expenseSoft,
              activeColor: AppColors.expense,
              onTap: () => onChanged(TransactionKind.expense),
            ),
          ),
        ],
      ),
    );
  }
}

class _KindTab extends StatelessWidget {
  const _KindTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeBg,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeBg;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : AppColors.textPrimary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.fieldFill,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Format angka 100000 -> 100.000
// ---------------------------------------------------------------------------

String _groupThousands(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => '.',
);

class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    if (digits.length > 12) digits = digits.substring(0, 12);

    final text = _groupThousands(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
