import 'package:dartz/dartz.dart' show Either, Unit, unit;
import 'package:flutter/foundation.dart';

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
    final category = _resolveCategory(m);
    final cleanTitle = m.description.trim();
    final cleanNote = (m.note ?? '').trim();

    debugPrint(
      '🏷️ [History] id=${m.id} desc="${m.description}" '
      'catId=${m.categoryId} rawCat=${m.category} '
      'mapped=${m.categoryId != null ? _categoryNameById[m.categoryId] : null}',
    );

    return HistoryTransaction(
      id: m.id,
      title: cleanTitle.isEmpty ? 'Tanpa keterangan' : cleanTitle,
      amount: m.amount,
      isIncome: m.isIncome,
      category: category,
      date: date,
      createdAt: DateTime.tryParse(m.createdAt ?? '') ?? date,
      note: cleanNote.isEmpty ? null : cleanNote,
    );
  }

  String _resolveCategory(RecentTransactionModel m) {
    final rawCategory = m.category?.trim() ?? '';
    if (rawCategory.isNotEmpty) {
      return rawCategory;
    }

    final categoryId = m.categoryId?.trim();
    if (categoryId != null && categoryId.isNotEmpty) {
      final mappedName = _categoryNameById[categoryId]?.trim();
      if (mappedName != null && mappedName.isNotEmpty) {
        return mappedName;
      }
    }

    final desc = m.description.trim().toLowerCase();
    final note = m.note?.trim().toLowerCase() ?? '';

    final isSaving =
        desc.contains('tabungan') ||
        desc.contains('wallet') ||
        note.contains('tabungan') ||
        note.contains('wallet');

    if (isSaving) {
      return 'Tabungan';
    }

    return m.isIncome ? 'Budget Bulanan' : 'Lainnya';
  }
}
