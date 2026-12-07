import 'package:get/get.dart';

import '../../../transactions/data/datasources/transaction_remote_datasource.dart';
import '../../data/repositories/history_repository_impl.dart';
import '../../domain/repositories/history_repository.dart';
import '../../domain/usecases/delete_history_usecase.dart';
import '../../domain/usecases/get_history_usecase.dart';
import '../controllers/history_controller.dart';

class HistoryBinding extends Bindings {
  @override
  void dependencies() {
    // TransactionRemoteDataSource sudah didaftarkan oleh TransactionBinding (InitialBinding).
    Get.lazyPut<HistoryRepository>(
      () => HistoryRepositoryImpl(Get.find<TransactionRemoteDataSource>()),
      fenix: true,
    );
    Get.lazyPut(() => GetHistoryUseCase(Get.find<HistoryRepository>()), fenix: true);
    Get.lazyPut(
      () => DeleteHistoryUseCase(Get.find<HistoryRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => HistoryController(
        Get.find<GetHistoryUseCase>(),
        Get.find<DeleteHistoryUseCase>(),
      ),
      fenix: true,
    );
  }
}