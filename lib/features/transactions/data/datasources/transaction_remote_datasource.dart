import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/transaction_input.dart';
import '../models/recent_transaction_model.dart';

abstract class TransactionRemoteDataSource {
  Future<List<RecentTransactionModel>> getRecent({int limit = 3});
  Future<void> create(TransactionInput input);
}

class TransactionRemoteDataSourceImpl implements TransactionRemoteDataSource {
  TransactionRemoteDataSourceImpl(this.dio);

  final Dio dio;

  /// GET /api/transactions?per_page=...
  @override
  Future<List<RecentTransactionModel>> getRecent({int limit = 3}) async {
    try {
      final res = await dio.get(
        ApiEndpoint.transactions,
        queryParameters: {'per_page': limit},
      );
      final list = (res.data as Map<String, dynamic>)['data'] as List<dynamic>;
      return list
          .map(
            (e) => RecentTransactionModel.fromJson(e as Map<String, dynamic>),
          )
          .take(limit)
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// POST /api/transactions
  @override
  Future<void> create(TransactionInput input) async {
    try {
      await dio.post(ApiEndpoint.transactions, data: _toBody(input));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  // Kalau nama field di TransactionInput berbeda, ubah di sini saja.
  Map<String, dynamic> _toBody(TransactionInput input) => {
        'category_id': input.categoryId,
        'wallet_id': input.walletId,
        if (input.savingsGoalId != null) 'savings_goal_id': input.savingsGoalId,
        'type': input.kind == TransactionKind.income ? 'income' : 'expense',
        'amount': input.amount,
        'transaction_date': Formatter.ymd(input.date),
        'description': input.title,
        if (input.note != null && input.note!.isNotEmpty) 'notes': input.note,
      };
}