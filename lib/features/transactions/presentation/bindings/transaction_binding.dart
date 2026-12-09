import 'package:budgetin_mobile/core/network/dio_client.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/transaction_local_datasource.dart';
import '../../data/datasources/transaction_remote_datasource.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/get_recent_transactions_usecase.dart';
import '../../domain/usecases/save_transaction_usecase.dart';
import '../controllers/transaction_controller.dart';

class TransactionBinding extends Bindings {
  @override
  void dependencies() {
    // Slicing: data lokal. Saat fetching, ganti ke:
    // TransactionRemoteDataSourceImpl(Get.find<DioClient>().dio)
    Get.lazyPut<TransactionRemoteDataSource>(
      () => TransactionRemoteDataSourceImpl(Get.find<DioClient>().dio),
    );
    Get.lazyPut<TransactionRepository>(
      () => TransactionRepositoryImpl(Get.find<TransactionRemoteDataSource>()),
      fenix: true,
    );
    Get.lazyPut(
      () => GetRecentTransactionsUseCase(Get.find<TransactionRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => SaveTransactionUseCase(Get.find<TransactionRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => TransactionController(
        Get.find<GetRecentTransactionsUseCase>(),
        Get.find<SaveTransactionUseCase>(),
      ),
      fenix: true,
    );
  }
}
