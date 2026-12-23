import 'package:dartz/dartz.dart' show Either, Unit, unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../../transactions/data/datasources/transaction_remote_datasource.dart';
import '../../../transactions/data/models/recent_transaction_model.dart';
import '../../domain/entities/history_transaction.dart';
import '../../domain/repositories/history_repository.dart';

/// Memakai datasource transaksi yang sama dengan Beranda.
class HistoryRepositoryImpl implements HistoryRepository {
  HistoryRepositoryImpl(this.remote);

  final TransactionRemoteDataSource remote;
  Map<String, String> _categoryNameById = const {};

  @override
  Future<Either<Failure, List<HistoryTransaction>>> getAll() {
    return guardCall(() async {
      await _loadCategoryLookup();
      final models = await remote.getAll();
      return models.map(_map).toList();
    });
  }

  @override
  Future<Either<Failure, Unit>> delete(String id) {
    return guardCall(() async {
      await remote.delete(id);
      return unit;
    });
  }

  Future<void> _loadCategoryLookup() async {
    try {
      final options = await remote.getFormOptions();
      final lookup = <String, String>{};
      for (final item in [
        ...options.incomeCategories,
        ...options.expenseCategories,
      ]) {
        final id = item.id.trim();
        final name = item.name.trim();
        if (id.isNotEmpty && name.isNotEmpty) {
          lookup[id] = name;
        }
      }
      if (lookup.isNotEmpty) {
        _categoryNameById = lookup;
      }
    } catch (_) {
      // Tetap lanjutkan jika gagal memuat lookup kategori.
    }
  }

  HistoryTransaction _map(RecentTransactionModel m) {
    final date = DateTime.tryParse(m.transactionDate ?? '') ?? DateTime.now();
    final cleanTitle = m.description.trim();
    final cleanNote = (m.note ?? '').trim();

    return HistoryTransaction(
      id: m.id,
      title: cleanTitle.isEmpty ? 'Tanpa keterangan' : cleanTitle,
      amount: m.amount,
      isIncome: m.isIncome,
      category: _resolveCategory(m),
      date: date,
      createdAt: DateTime.tryParse(m.createdAt ?? '') ?? date,
      note: cleanNote.isEmpty ? null : cleanNote,
    );
  }

  /// Sumber dari server didahulukan, bukan ditebak dari judul.
  String _resolveCategory(RecentTransactionModel m) {
    if (m.isSavings) return 'Tabungan';

    final rawCategory = m.category?.trim() ?? '';
    if (rawCategory.isNotEmpty) return rawCategory;

    final mappedName = _categoryNameById[m.categoryId]?.trim() ?? '';
    if (mappedName.isNotEmpty) return mappedName;

    return m.isIncome ? 'Budget Bulanan' : 'Lainnya';
  }
}