import '../../../transactions/domain/entities/transaction_input.dart';
import '../models/dashboard_model.dart';
import '../models/yearly_expense_model.dart';

abstract class DashboardRemoteDataSource {
  Future<DashboardModel> getSummary();
  Future<YearlyExpenseModel> getYearlyExpense(int year);
  Future<void> saveTransaction(TransactionInput input);
}

/// Data contoh sampai endpoint ringkasan & pengeluaran tahunan tersedia.
/// Transaksi asli ditangani TransactionRemoteDataSource; saveTransaction di sini
/// hanya mencatat ke memori supaya saldo & grafik contoh ikut berubah.
///
/// PENTING: harus satu instance saja (jangan dibuat ulang tiap dipanggil).
class DashboardMockDataSource implements DashboardRemoteDataSource {
  static const int _baseBalance = 1650000;
  static const int _baseSavings = 10650000;
  static const int _baseSpending = 2350000;
  static const int _monthlyBudget = 4000000;

  /// Transaksi yang ditambah user (yang terbaru di akhir list).
  final List<TransactionInput> _added = [];

  @override
  Future<void> saveTransaction(TransactionInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _added.add(input);
  }

  @override
  Future<DashboardModel> getSummary() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));

    var balance = _baseBalance;
    var savings = _baseSavings;
    var spending = _baseSpending;

    for (final t in _added) {
      final isIncome = t.kind == TransactionKind.income;
      if (isIncome) {
        balance += t.amount;
        if (t.category == 'Tabungan') savings += t.amount;
      } else {
        spending += t.amount;
        if (t.source == 'Tabungan') {
          savings -= t.amount;
        } else {
          balance -= t.amount;
        }
      }
    }

    final spendingPercent =
        (spending * 100 / _monthlyBudget).clamp(0.0, 100.0).toDouble();

    return DashboardModel(
      userName: 'Nadia',
      balance: balance,
      balanceBadge: '-15 hari',
      balanceNote: 'Dengan perkiraan pengeluaran bulan ini: Rp. 55.000',
      savings: savings,
      savingsNote:
          'Kamu masih perlu menabung Rp. 10.000.000 lagi untuk mencapai wishlist.',
      monthlyExpense: 650000,
      budgetUsedPercent: 4.5,
      categoryExpenses: const [
        CategoryExpenseModel(name: 'Transportasi', percent: 35),
        CategoryExpenseModel(name: 'Tinggal', percent: 60),
        CategoryExpenseModel(name: 'Makan', percent: 80),
        CategoryExpenseModel(name: 'Jajan', percent: 65),
        CategoryExpenseModel(name: 'Lainnya', percent: 30),
      ],
      spendingPercent: spendingPercent,
      spendingAmount: spending,
      spendingCaption: 'Terpakai dari Rp. 4.000.000',
    );
  }

  @override
  Future<YearlyExpenseModel> getYearlyExpense(int year) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));

    const baseTotals = [
      500000, 560000, 640000, 600000, 800000, 800000,
      800000, 620000, 800000, 1250000, 680000, 600000,
    ];
    const shares = [0.35, 0.20, 0.20, 0.15, 0.10];
    const names = ['Makan', 'Transportasi', 'Tempat Tinggal', 'Jajan', 'Lainnya'];

    final isCurrentYear = year == DateTime.now().year;
    final factor = isCurrentYear ? 1.0 : 0.85;

    final months = <MonthlyExpenseModel>[];
    var yearTotal = 0;
    for (var i = 0; i < baseTotals.length; i++) {
      final monthNo = i + 1;
      final baseTotal = ((baseTotals[i] * factor) / 1000).round() * 1000;

      // kategori dasar
      final amounts = <String, int>{
        for (var c = 0; c < names.length; c++)
          names[c]: (baseTotal * shares[c]).round(),
      };

      // tambahkan pengeluaran yang diinput user di bulan & tahun ini
      var total = baseTotal;
      for (final t in _added) {
        if (t.kind != TransactionKind.expense) continue;
        if (t.date.year != year || t.date.month != monthNo) continue;
        amounts[t.category] = (amounts[t.category] ?? 0) + t.amount;
        total += t.amount;
      }

      yearTotal += total;
      months.add(
        MonthlyExpenseModel(
          month: monthNo,
          percent: total / 20000, // anggap budget bulanan Rp 2.000.000
          total: total,
          categories: [
            for (final e in amounts.entries)
              MonthCategoryExpenseModel(name: e.key, amount: e.value),
          ],
        ),
      );
    }

    return YearlyExpenseModel(
      year: year,
      total: yearTotal,
      budgetUsedPercent: isCurrentYear ? 36 : 31,
      months: months,
    );
  }
}