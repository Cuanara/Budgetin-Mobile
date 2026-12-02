import 'package:flutter/services.dart';

/// 1200000 -> "1.200.000"
String groupThousands(int value) => value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

/// 3000000 -> "Rp 3 jt", 840000 -> "Rp 840 rb"
String compactRupiah(int v) {
  if (v >= 1000000) {
    final m = v / 1000000;
    final s = m
        .toStringAsFixed(m >= 10 ? 0 : 1)
        .replaceAll('.', ',')
        .replaceAll(RegExp(r',0$'), '');
    return 'Rp $s jt';
  }
  if (v >= 1000) return 'Rp ${(v / 1000).round()} rb';
  return 'Rp $v';
}

class ThousandsInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    if (digits.length > 12) digits = digits.substring(0, 12);

    final text = groupThousands(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}