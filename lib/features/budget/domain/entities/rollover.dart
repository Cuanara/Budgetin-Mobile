const _monthNames = [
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

/// Nama bulan dalam bahasa Indonesia (1-12).
String monthName(int month) {
  if (month < 1 || month > 12) return '-';
  return _monthNames[month - 1];
}

enum RolloverDestination { nextMonth, savings }

/// Permintaan alokasi sisa budget.
class RolloverRequest {
  const RolloverRequest({
    required this.destination,
    required this.label,
    required this.sourceMonth,
    required this.sourceYear,
    this.savingsGoalId,
  });

  final RolloverDestination destination;

  /// Nama tujuan untuk ditampilkan di toast.
  final String label;

  /// Periode sumber rollover, dari hasil GET rollover/check.
  final int sourceMonth;
  final int sourceYear;

  /// Wajib diisi kalau [destination] == savings.
  final String? savingsGoalId;
}

/// Hasil GET /budgets/rollover/check.
class RolloverCheck {
  const RolloverCheck({
    required this.hasRollover,
    required this.remaining,
    required this.income,
    required this.used,
    required this.month,
    required this.year,
  });

  final bool hasRollover;

  /// Sisa budget bulan lalu.
  final int remaining;

  /// Total budget (pemasukan) bulan lalu.
  final int income;

  /// Total yang terpakai bulan lalu.
  final int used;

  /// Periode yang sudah berakhir.
  final int month;
  final int year;
}

/// Satu baris riwayat dari GET /budgets/rollover/history.
class RolloverHistoryItem {
  const RolloverHistoryItem({
    required this.id,
    required this.month,
    required this.year,
    required this.destination,
    required this.destinationLabel,
    required this.amount,
    required this.totalIncome,
    required this.totalUsed,
    this.allocatedAt,
  });

  final String id;
  final int month;
  final int year;
  final DateTime? allocatedAt;
  final RolloverDestination destination;

  /// Contoh: "Tabungan - Wishlist" atau "Budget Bulan Depan".
  final String destinationLabel;
  final int amount;
  final int totalIncome;
  final int totalUsed;
}