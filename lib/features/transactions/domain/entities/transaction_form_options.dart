import 'transaction_input.dart';

/// Data pilihan untuk form "Tambah transaksi", semuanya dari API:
/// wallet, tujuan tabungan, dan kategori (dipisah pemasukan / pengeluaran).
class TransactionFormOptions {
  const TransactionFormOptions({
    required this.wallets,
    required this.savingsGoals,
    required this.incomeCategories,
    required this.expenseCategories,
  });

  final List<FormOption> wallets;
  final List<FormOption> savingsGoals;
  final List<FormOption> incomeCategories;
  final List<FormOption> expenseCategories;

  /// Kategori bawaan yang dikirim ke backend (kategori pertama dari tiap tipe).
  String? get incomeCategoryId =>
      incomeCategories.isEmpty ? null : incomeCategories.first.id;

  String? get expenseCategoryId =>
      expenseCategories.isEmpty ? null : expenseCategories.first.id;
}