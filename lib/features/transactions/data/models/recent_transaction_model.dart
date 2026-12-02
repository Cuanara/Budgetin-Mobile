import '../../domain/entities/recent_transaction.dart';

class RecentTransactionModel {
  const RecentTransactionModel({
    required this.id,
    required this.description,
    required this.amount,
    required this.isIncome,
    this.transactionDate,
  });

  final String id;
  final String description;
  final int amount;
  final bool isIncome;
  final String? transactionDate; // "2026-11-20"

  factory RecentTransactionModel.fromJson(Map<String, dynamic> json) {
    return RecentTransactionModel(
      id: json['id'].toString(),
      description: json['description']?.toString() ?? '',
      amount: _toInt(json['amount']),
      isIncome: json['type']?.toString() == 'income',
      transactionDate: json['transaction_date']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'amount': amount,
        'type': isIncome ? 'income' : 'expense',
        'transaction_date': transactionDate,
      };

  // Laravel kadang mengirim angka sebagai string ("50000.00"), jadi dibaca aman
  static int _toInt(dynamic v) {
    if (v is num) return v.toInt();
    return num.tryParse(v?.toString() ?? '')?.toInt() ?? 0;
  }

  RecentTransaction toEntity() => RecentTransaction(
        id: id,
        title: description.isEmpty ? 'Tanpa keterangan' : description,
        amount: amount,
        type: isIncome ? TransactionType.income : TransactionType.expense,
        date: DateTime.tryParse(transactionDate ?? ''),
      );
}