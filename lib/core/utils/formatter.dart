class Formatter {
  Formatter._();

  static const _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String monthName(int month) => _months[month - 1];
  static String monthShort(int month) => _shortMonths[month - 1];

  static String thousands(int value) {
    final s = value.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  /// dot: true -> "Rp. 1.650.000" (seperti di kartu Figma), false -> "Rp 45.000"
  static String rupiah(int value, {bool dot = false}) =>
      '${value < 0 ? '-' : ''}Rp${dot ? '.' : ''} ${thousands(value)}';

  static String rupiahSigned(int value, {required bool income}) =>
      '${income ? '+' : '-'}Rp ${thousands(value)}';

  static String percent(double v) {
    final text = v == v.roundToDouble()
        ? v.round().toString()
        : v.toStringAsFixed(1).replaceAll('.', ',');
    return '$text%';
  }

  static String longDate(DateTime d) =>
      '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

  static String shortDate(DateTime d) =>
      '${d.day} ${_shortMonths[d.month - 1]} ${d.year}';

  /// Format yyyy-MM-dd untuk dikirim ke API
  static String ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// "10.24" (hari ini), "Kemarin", atau "2 hari lalu"
  static String notificationTime(DateTime t, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final day = DateTime(t.year, t.month, t.day);
    final diff = today.difference(day).inDays;

    if (diff <= 0) {
      return '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';
    }
    if (diff == 1) return 'Kemarin';
    return '$diff hari lalu';
  }
}
