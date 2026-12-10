import '../../domain/entities/recent_transaction.dart';

class RecentTransactionModel {
  const RecentTransactionModel({
    required this.id,
    required this.description,
    required this.amount,
    required this.isIncome,
    this.transactionDate,
    this.category,
    this.note,
    this.createdAt,
  });

  final String id;
  final String description;
  final int amount;
  final bool isIncome;
  final String? transactionDate; // "2026-11-20"
  final String? category;
  final String? note;
  final String? createdAt; // ISO 8601

  factory RecentTransactionModel.fromJson(Map<String, dynamic> json) {
    // API bisa mengirim kategori sebagai teks atau objek {name: ...}
    final rawCategory = json['category'];
    final category = rawCategory is Map
        ? rawCategory['name']?.toString()
        : rawCategory?.toString();

    return RecentTransactionModel(
      id: json['id'].toString(),
      description: json['description']?.toString() ?? '',
      amount: _toInt(json['amount']),
      isIncome: json['type']?.toString() == 'income',
      transactionDate: json['transaction_date']?.toString(),
      category: category,
      note: (json['notes'] ?? json['note'])?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'amount': amount,
        'type': isIncome ? 'income' : 'expense',
        'transaction_date': transactionDate,
        'category': category,
        'notes': note,
        'created_at': createdAt,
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