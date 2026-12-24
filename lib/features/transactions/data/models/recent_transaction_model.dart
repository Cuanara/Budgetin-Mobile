import '../../domain/entities/recent_transaction.dart';

class RecentTransactionModel {
  const RecentTransactionModel({
    required this.id,
    required this.description,
    required this.amount,
    required this.isIncome,
    this.transactionDate,
    this.categoryId,
    this.category,
    this.note,
    this.createdAt,
    this.source,
    this.savingsGoalId,
  });

  final String id;
  final String description;
  final int amount;
  final bool isIncome;
  final String? transactionDate; // "2026-11-20"
  final String? categoryId;
  final String? category;
  final String? note;
  final String? createdAt; // ISO 8601
  final String? source; // "budget" atau "savings"
  final String? savingsGoalId;

  /// True jika transaksi ini milik Tabungan.
  bool get isSavings =>
      source?.toLowerCase() == 'savings' || savingsGoalId != null;

  factory RecentTransactionModel.fromJson(Map<String, dynamic> json) {
    final rawCategory =
        json['category'] ??
        json['budget_category'] ??
        json['category_name'] ??
        json['categoryName'];

    final category = _extractCategoryName(rawCategory);
    final categoryId = _cleanText(json['category_id']);

    final rawDescription =
        (json['description'] ?? json['title'] ?? json['name'] ?? '')
            .toString();

    final newlineIndex = rawDescription.indexOf('\n');
    final String title;
    String? note;

    if (newlineIndex < 0) {
      title = rawDescription.trim();
    } else {
      title = rawDescription.substring(0, newlineIndex).trim();
      final rest = rawDescription.substring(newlineIndex + 1).trim();
      note = rest.isEmpty ? null : rest;
    }

    final separateNote = (json['notes'] ?? json['note'])?.toString().trim();
    if (separateNote != null && separateNote.isNotEmpty) {
      if (title.isEmpty && separateNote != rawDescription.trim()) {
        // Biarkan title kosong agar jatuh ke fallback 'Tanpa keterangan'
      } else if (separateNote != title) {
        note = separateNote;
      }
    }

    return RecentTransactionModel(
      id: json['id'].toString(),
      description: title,
      amount: _toInt(json['amount']),
      isIncome: json['type']?.toString() == 'income',
      transactionDate: json['transaction_date']?.toString(),
      categoryId: categoryId,
      category: category,
      note: note,
      createdAt: json['created_at']?.toString(),
      source: _cleanText(json['source']),
      savingsGoalId: _cleanText(json['savings_goal_id']),
    );
  }

  static String? _cleanText(dynamic raw) {
    final text = raw?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static String? _extractCategoryName(dynamic raw) {
    if (raw is Map) {
      return _cleanText(
        raw['name'] ?? raw['title'] ?? raw['label'] ?? raw['category_name'],
      );
    }
    return _cleanText(raw);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'amount': amount,
        'type': isIncome ? 'income' : 'expense',
        'transaction_date': transactionDate,
        'category_id': categoryId,
        'category': category,
        'notes': note,
        'created_at': createdAt,
        'source': source,
        'savings_goal_id': savingsGoalId,
      };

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
      category: category,
    );
}