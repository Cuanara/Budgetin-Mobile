import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/widgets/app_toast.dart';

class NewTargetResult {
  const NewTargetResult({required this.name, this.target});

  final String name;
  final int? target;
}

/// Null kalau dialog dibatalkan.
Future<NewTargetResult?> showAddTargetDialog(
  BuildContext context, {
  List<String> existingNames = const [],
}) {
  return showDialog<NewTargetResult>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _AddTargetDialog(existingNames: existingNames),
  );
}

class _AddTargetDialog extends StatefulWidget {
  const _AddTargetDialog({this.existingNames = const []});

  final List<String> existingNames;

  @override
  State<_AddTargetDialog> createState() => _AddTargetDialogState();
}

class _AddTargetDialogState extends State<_AddTargetDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _targetC = TextEditingController();

  @override
  void dispose() {
    _nameC.dispose();
    _targetC.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameC.text.trim();
    final rawTarget = _targetC.text.trim().replaceAll('.', '');
    final parsedTarget = rawTarget.isEmpty ? null : int.tryParse(rawTarget);

    if (!(_formKey.currentState?.validate() ?? false)) {
      if (name.isEmpty) {
        AppToast.info('Kamu belum mengisi nama target.');
      } else if (rawTarget.isEmpty || parsedTarget == null || parsedTarget <= 0) {
        AppToast.info('Kamu belum mengisi nominal target.');
      }
      return;
    }

    if (rawTarget.isEmpty || parsedTarget == null || parsedTarget <= 0) {
      AppToast.info('Kamu belum mengisi target.');
      return;
    }

    Navigator.of(context).pop(
      NewTargetResult(
        name: name,
        target: parsedTarget,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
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
                        'Tambah Target',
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
                const SizedBox(height: 14),
                const _Label('Nama Target'),
                TextFormField(
                  controller: _nameC,
                  textCapitalization: TextCapitalization.sentences,
                  style: _inputStyle,
                  decoration: _decoration(hint: 'Contoh: Dufan'),
                  validator: (value) {
                    final name = value?.trim() ?? '';

                    if (name.isEmpty) {
                      return 'Nama target wajib diisi';
                    }

                    final duplicate = widget.existingNames.any(
                      (existingName) =>
                          existingName.trim().toLowerCase() ==
                          name.toLowerCase(),
                    );

                    if (duplicate) {
                      return 'Nama target sudah digunakan';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 12),
                const _Label('Target'),
                TextFormField(
                  controller: _targetC,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsInputFormatter()],
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _decoration(hint: '0', prefixText: 'Rp '),
                  validator: (value) {
                    final raw = value?.trim().replaceAll('.', '') ?? '';

                    if (raw.isEmpty) {
                      return 'Target wajib diisi';
                    }

                    final parsed = int.tryParse(raw);
                    if (parsed == null || parsed <= 0) {
                      return 'Nominal target tidak valid';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 18),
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
                            'Tambah',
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

const _inputStyle = TextStyle(fontSize: 12, color: AppColors.textPrimary);

InputDecoration _decoration({String? hint, String? prefixText}) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color),
  );

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
    prefixText: prefixText,
    prefixStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
    errorStyle: const TextStyle(
      fontSize: 9,
      height: 1.2,
      color: AppColors.expense,
    ),
    filled: true,
    fillColor: AppColors.fieldFill,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    border: border(Colors.transparent),
    enabledBorder: border(Colors.transparent),
    focusedBorder: border(AppColors.primary),
    errorBorder: border(AppColors.expense),
    focusedErrorBorder: border(AppColors.expense),
  );
}