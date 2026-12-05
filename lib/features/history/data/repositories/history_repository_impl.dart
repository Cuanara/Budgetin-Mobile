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

  @override
  Future<Either<Failure, List<HistoryTransaction>>> getAll() {
    return guardCall(() async {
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

  HistoryTransaction _map(RecentTransactionModel m) {
    final date = DateTime.tryParse(m.transactionDate ?? '') ?? DateTime.now();
    final category = (m.category == null || m.category!.isEmpty)
        ? 'Lainnya'
        : m.category!;
    final note = (m.note == null || m.note!.trim().isEmpty) ? null : m.note;

    return HistoryTransaction(
      id: m.id,
      title: m.description.isEmpty ? 'Tanpa keterangan' : m.description,
      amount: m.amount,
      isIncome: m.isIncome,
      category: category,
      date: date,
      createdAt: DateTime.tryParse(m.createdAt ?? '') ?? date,
      note: note,
    );
  }
}