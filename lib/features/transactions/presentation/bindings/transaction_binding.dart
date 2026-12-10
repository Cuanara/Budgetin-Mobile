import 'package:budgetin_mobile/core/network/dio_client.dart';
import 'package:get/get.dart';

import '../../data/datasources/transaction_remote_datasource.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/get_recent_transactions_usecase.dart';
import '../../domain/usecases/save_transaction_usecase.dart';
import '../controllers/transaction_controller.dart';

class TransactionBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TransactionRemoteDataSource>(
      () => TransactionRemoteDataSourceImpl(
        Get.find<DioClient>().dio,
      ),
      fenix: true,
    );

    Get.lazyPut<TransactionRepository>(
      () => TransactionRepositoryImpl(
        Get.find<TransactionRemoteDataSource>(),
      ),
      fenix: true,
    );

    Get.lazyPut<GetRecentTransactionsUseCase>(
      () => GetRecentTransactionsUseCase(
        Get.find<TransactionRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<SaveTransactionUseCase>(
      () => SaveTransactionUseCase(
        Get.find<TransactionRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<TransactionController>(
      () => TransactionController(
        Get.find<GetRecentTransactionsUseCase>(),
        Get.find<SaveTransactionUseCase>(),
      ),
      fenix: true,
    );
  }
}