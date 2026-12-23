import 'package:budgetin_mobile/core/utils/app_date_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/transaction_input.dart';

const _quickAmounts = [10000, 20000, 50000, 100000];

const _budgetWalletOptionId = 'wallet-option-budget-bulanan';
const _savingsWalletOptionId = 'wallet-option-tabungan';

/// Wallet bawaan backend yang dipakai untuk tiap pilihan di form.
/// Urutan = prioritas. Nama di form tetap "Budget Bulanan" dan "Tabungan",
/// hanya wallet di belakangnya yang memakai wallet bawaan setiap user.
const _budgetWalletNames = ['main wallet', 'budget bulanan'];
const _savingsWalletNames = ['wishlist', 'tabungan', 'main tabungan'];

/// Pilihan "Wishlist" sementara, dipakai selama user belum punya wishlist.
const _emptyWishlistOptionId = 'savings-option-wishlist-kosong';
const _noWishlistMessage = 'Anda belum membuat wishlist';

class _WalletChoice {
  const _WalletChoice({
    required this.optionId,
    required this.name,
    required this.walletId,
  });

  final String optionId;
  final String name;

  /// ID wallet asli dari API. Tidak menggunakan ID buatan Flutter.
  final String? walletId;
}

class _SelectOption {
  const _SelectOption({
    required this.id,
    required this.name,
    this.enabled = true,
    this.helperText,
  });

  final String id;
  final String name;
  final bool enabled;
  final String? helperText;
}

List<_SelectOption> _toSelectOptions(List<FormOption> options) {
  return [
    for (final option in options)
      _SelectOption(id: option.id, name: option.name),
  ];
}

Future<TransactionInput?> showTransactionFormDialog(
  BuildContext context, {
  required List<FormOption> wallets,
  required List<FormOption> savingsGoals,

  /// Kategori yang benar-benar ada di alokasi Budget.
  /// `id` setiap opsi harus berisi category_id, bukan allocation id.
  required List<FormOption> budgetExpenseCategories,
  required String incomeCategoryId,
  required String savingsExpenseCategoryId,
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
      budgetExpenseCategories: budgetExpenseCategories,
      incomeCategoryId: incomeCategoryId,
      savingsExpenseCategoryId: savingsExpenseCategoryId,
    ),
    transitionBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );

      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1).animate(curved),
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
    required this.budgetExpenseCategories,
    required this.incomeCategoryId,
    required this.savingsExpenseCategoryId,
    this.initialKind = TransactionKind.income,
  });

  final TransactionKind initialKind;
  final List<FormOption> wallets;
  final List<FormOption> savingsGoals;
  final List<FormOption> budgetExpenseCategories;
  final String incomeCategoryId;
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

  String? _walletOptionId;
  String? _savingsGoalId;
  String? _budgetExpenseCategoryId;
  DateTime? _date;
  bool _showNoWishlist = false;

  bool get _isIncome => _kind == TransactionKind.income;

  bool get _showSavings => _walletOptionId == _savingsWalletOptionId;

  bool get _showBudgetExpenseCategory => !_isIncome && !_showSavings;

  /// Cari wallet berdasarkan daftar nama (urutan = prioritas).
  String? _findWalletId(List<String> namesInPriority) {
    for (final name in namesInPriority) {
      for (final wallet in widget.wallets) {
        if (wallet.name.trim().toLowerCase() != name) continue;

        final id = wallet.id.trim();
        if (id.isNotEmpty) return id;
      }
    }

    return null;
  }

  List<_WalletChoice> get _walletChoices {
    return [
      _WalletChoice(
        optionId: _budgetWalletOptionId,
        name: 'Budget Bulanan',
        walletId: _findWalletId(_budgetWalletNames),
      ),
      _WalletChoice(
        optionId: _savingsWalletOptionId,
        name: 'Tabungan',
        walletId: _findWalletId(_savingsWalletNames),
      ),
    ];
  }

  List<_SelectOption> get _walletSelectOptions {
    return [
      for (final choice in _walletChoices)
        _SelectOption(
          id: choice.optionId,
          name: choice.name,
          enabled: choice.walletId != null,
          helperText: choice.walletId == null ? 'Belum tersedia' : null,
        ),
    ];
  }

  bool get _hasAvailableWallet {
    return _walletChoices.any((choice) => choice.walletId != null);
  }

  String? get _defaultWalletOptionId {
    for (final choice in _walletChoices) {
      if (choice.optionId == _budgetWalletOptionId && choice.walletId != null) {
        return choice.optionId;
      }
    }

    return null;
  }

  /// Tabungan "Wishlist" dari API. Null jika user belum punya wishlist.
  FormOption? get _wishlistGoal {
    for (final goal in widget.savingsGoals) {
      if (goal.name.trim().toLowerCase() == 'wishlist') return goal;
    }

    return null;
  }

  /// Pemasukan: "Wishlist" selalu ada dan berada paling atas.
  /// Pengeluaran: "Wishlist" disembunyikan karena ditolak server (422).
  List<_SelectOption> get _savingsSelectOptions {
    final wishlist = _wishlistGoal;

    return [
      if (_isIncome)
        _SelectOption(
          id: wishlist?.id ?? _emptyWishlistOptionId,
          name: 'Wishlist',
        ),
      ..._toSelectOptions([
        for (final goal in widget.savingsGoals)
          if (goal.id != wishlist?.id) goal,
      ]),
    ];
  }

  String? get _defaultSavingsGoalId {
    final options = _savingsSelectOptions;
    return options.isEmpty ? null : options.first.id;
  }

  /// Langsung memilih kategori pertama Budget seperti pada Tabungan.
  String? get _defaultBudgetExpenseCategoryId {
    return widget.budgetExpenseCategories.isEmpty
        ? null
        : widget.budgetExpenseCategories.first.id;
  }

  _WalletChoice? _walletChoiceOf(String? optionId) {
    for (final choice in _walletChoices) {
      if (choice.optionId == optionId) return choice;
    }

    return null;
  }

  FormOption? _optionOf(List<FormOption> list, String? id) {
    for (final option in list) {
      if (option.id == id) return option;
    }

    return null;
  }

  int get _amountValue {
    return int.tryParse(_amountC.text.replaceAll('.', '')) ?? 0;
  }

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _date = today;
    _dateC.text = formatAppDate(today);

    _walletOptionId = _defaultWalletOptionId;

    if (_showSavings) {
      _savingsGoalId = _defaultSavingsGoalId;
    }

    if (_showBudgetExpenseCategory) {
      _budgetExpenseCategoryId = _defaultBudgetExpenseCategoryId;
    }
  }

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
      _showNoWishlist = false;
      _walletOptionId = _defaultWalletOptionId;

      _savingsGoalId = _showSavings ? _defaultSavingsGoalId : null;

      _budgetExpenseCategoryId = _showBudgetExpenseCategory
          ? _defaultBudgetExpenseCategoryId
          : null;
    });
  }

  void _selectWallet(String? value) {
    if (value != null) {
      final choice = _walletChoiceOf(value);

      if (choice == null || choice.walletId == null) return;
    }

    setState(() {
      _walletOptionId = value;
      _showNoWishlist = false;

      _savingsGoalId = _showSavings ? _defaultSavingsGoalId : null;

      _budgetExpenseCategoryId = _showBudgetExpenseCategory
          ? _defaultBudgetExpenseCategoryId
          : null;
    });
  }

  void _setQuick(int value) {
    final text = _groupThousands(value);

    _amountC.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );

    setState(() {});
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null || !mounted) return;

    final selectedDate = DateTime(picked.year, picked.month, picked.day);

    setState(() {
      _date = selectedDate;
      _dateC.text = formatAppDate(selectedDate);
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final walletChoice = _walletChoiceOf(_walletOptionId);
    final walletId = walletChoice?.walletId;
    final date = _date;

    if (walletChoice == null ||
        walletId == null ||
        walletId.trim().isEmpty ||
        date == null) {
      return;
    }

    final note = _noteC.text.trim();

    late final String category;
    late final String categoryId;
    String? savingsGoalId;

    if (_showSavings) {
      if (_savingsGoalId == _emptyWishlistOptionId) {
        setState(() => _showNoWishlist = true);
        return;
      }

      final goal = _optionOf(widget.savingsGoals, _savingsGoalId);

      if (goal == null || goal.id.trim().isEmpty) return;

      category = goal.name;
      savingsGoalId = goal.id.trim();

      categoryId =
          (_isIncome
                  ? widget.incomeCategoryId
                  : widget.savingsExpenseCategoryId)
              .trim();
    } else if (_isIncome) {
      category = 'Budget Bulanan';
      categoryId = widget.incomeCategoryId.trim();
    } else {
      final budgetCategory = _optionOf(
        widget.budgetExpenseCategories,
        _budgetExpenseCategoryId,
      );

      if (budgetCategory == null) return;

      category = budgetCategory.name;
      categoryId = budgetCategory.id.trim();
    }

    if (categoryId.isEmpty) return;

    Navigator.of(context).pop(
      TransactionInput(
        kind: _kind,
        amount: _amountValue,
        title: _titleC.text.trim(),
        category: category,
        categoryId: categoryId,
        walletId: walletId,
        savingsGoalId: savingsGoalId,
        source: walletChoice.name,
        date: date,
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
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _KindToggle(kind: _kind, onChanged: _setKind),
                const SizedBox(height: 12),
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
                          'Rp',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    validator: (_) {
                      return _amountValue <= 0 ? 'Nominal wajib diisi' : null;
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final amount in _quickAmounts)
                      _QuickChip(
                        label: _groupThousands(amount),
                        selected: _amountValue == amount,
                        onTap: () => _setQuick(amount),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _Field(
                  label: _isIncome ? 'Judul Pemasukan' : 'Judul Pengeluaran',
                  required: true,
                  child: TextFormField(
                    controller: _titleC,
                    textCapitalization: TextCapitalization.sentences,
                    style: _inputStyle,
                    decoration: _decoration(
                      hint: _isIncome ? 'Contoh: Gaji' : 'Contoh: Makan siang',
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
                _buildDropdowns(),
                const SizedBox(height: 12),
                _Field(
                  label: 'Tanggal Transaksi',
                  required: true,
                  child: TextFormField(
                    controller: _dateC,
                    readOnly: true,
                    onTap: _pickDate,
                    style: _inputStyle,
                    decoration: _decoration(
                      suffix: const Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Tanggal wajib diisi';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),
                _Field(
                  label: 'Tambah Catatan (Opsional)',
                  child: TextFormField(
                    controller: _noteC,
                    minLines: 3,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    style: _inputStyle,
                    decoration: _decoration(hint: 'Ketik catatan di sini'),
                  ),
                ),
                const SizedBox(height: 16),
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
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Data otomatis memengaruhi saldo dan budget sesuai sumber transaksi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdowns() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Field(
          label: _isIncome ? 'Sumber Pemasukan' : 'Sumber Pengeluaran',
          required: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TransactionSelect(
                key: ValueKey('wallet-$_kind-$_walletOptionId'),
                value: _walletOptionId,
                items: _walletSelectOptions,
                onChanged: _selectWallet,
              ),
              if (!_hasAvailableWallet)
                const Padding(
                  padding: EdgeInsets.only(top: 5, left: 12),
                  child: Text(
                    'Wallet Budget Bulanan atau Tabungan belum tersedia di API.',
                    style: TextStyle(
                      fontSize: 9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_showSavings) ...[
          const SizedBox(height: 12),
          _Field(
            label: 'Kategori Tabungan',
            required: true,
            child: _TransactionSelect(
              key: ValueKey('savings-goal-$_kind-$_savingsGoalId'),
              value: _savingsGoalId,
              items: _savingsSelectOptions,
              onChanged: (value) {
                setState(() {
                  _savingsGoalId = value;
                  _showNoWishlist = value == _emptyWishlistOptionId;
                });
              },
            ),
          ),
          if (!_isIncome && _savingsSelectOptions.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 5, left: 12),
              child: Text(
                'Belum ada target tabungan selain Wishlist',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ),
          if (_showNoWishlist)
            const Padding(
              padding: EdgeInsets.only(top: 5, left: 12),
              child: Text(
                _noWishlistMessage,
                style: TextStyle(fontSize: 11, color: AppColors.expense),
              ),
            ),
        ] else if (_showBudgetExpenseCategory) ...[
          const SizedBox(height: 12),
          _Field(
            label: 'Kategori',
            required: true,
            child: _TransactionSelect(
              key: ValueKey('budget-category-$_budgetExpenseCategoryId'),
              value: _budgetExpenseCategoryId,
              items: _toSelectOptions(widget.budgetExpenseCategories),
              onChanged: (value) {
                setState(() => _budgetExpenseCategoryId = value);
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _TransactionSelect extends StatefulWidget {
  const _TransactionSelect({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String? value;
  final List<_SelectOption> items;
  final ValueChanged<String?> onChanged;

  @override
  State<_TransactionSelect> createState() => _TransactionSelectState();
}

class _TransactionSelectState extends State<_TransactionSelect> {
  final _portal = OverlayPortalController();
  final _link = LayerLink();

  bool _open = false;

  void _toggle() {
    if (_portal.isShowing) {
      _portal.hide();
    } else {
      _portal.show();
    }

    setState(() => _open = _portal.isShowing);
  }

  void _close() {
    if (_portal.isShowing) _portal.hide();
    if (mounted) setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: widget.value,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (selected) {
        final exists = widget.items.any(
          (item) => item.id == selected && item.enabled,
        );

        return exists ? null : 'Wajib dipilih';
      },
      builder: (field) {
        _SelectOption? selectedOption;

        for (final option in widget.items) {
          if (option.id == field.value) {
            selectedOption = option;
            break;
          }
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                CompositedTransformTarget(
                  link: _link,
                  child: OverlayPortal(
                    controller: _portal,
                    overlayChildBuilder: (_) => _buildMenu(field, width),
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
                                  selectedOption?.name ?? 'Pilih',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: selectedOption == null
                                        ? AppColors.textSecondary
                                        : AppColors.textPrimary,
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
                ),
                if (field.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 5, left: 12),
                    child: Text(
                      field.errorText ?? 'Wajib dipilih',
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.expense,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMenu(FormFieldState<String> field, double width) {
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
                    border: Border.all(color: const Color(0xFFE7EAE7)),
                  ),
                  child: widget.items.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text(
                            'Tidak ada pilihan',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < widget.items.length; i++)
                              Padding(
                                padding: EdgeInsets.only(
                                  bottom: i == widget.items.length - 1 ? 0 : 2,
                                ),
                                child: _TransactionSelectOption(
                                  label: widget.items[i].name,
                                  helperText: widget.items[i].helperText,
                                  enabled: widget.items[i].enabled,
                                  selected: widget.items[i].id == field.value,
                                  onTap: () {
                                    final id = widget.items[i].id;
                                    _close();
                                    field.didChange(id);
                                    widget.onChanged(id);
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
    );
  }
}

class _TransactionSelectOption extends StatelessWidget {
  const _TransactionSelectOption({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.helperText,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final String? helperText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = !enabled
        ? AppColors.textSecondary
        : selected
            ? const Color(0xFF164D39)
            : const Color(0xFF777777);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          height: 32,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE7F4E8) : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
              if (helperText != null) ...[
                const SizedBox(width: 6),
                Text(
                  helperText!,
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const _inputStyle = TextStyle(fontSize: 12, color: AppColors.textPrimary);

InputDecoration _decoration({String? hint, Widget? prefix, Widget? suffix}) {
  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color, width: width),
    );
  }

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
              label: 'Pemasukan',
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
    return Material(
      color: selected ? activeBg : Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? activeColor : AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? activeColor : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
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
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE7F4E8) : AppColors.fieldFill,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

String _groupThousands(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buf = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buf.write('.');
    }
    buf.write(digits[i]);
  }

  return negative ? '-${buf.toString()}' : buf.toString();
}

class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final parsed = int.tryParse(digitsOnly) ?? 0;
    final formatted = _groupThousands(parsed);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}