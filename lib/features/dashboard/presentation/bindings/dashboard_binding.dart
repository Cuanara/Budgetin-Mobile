import 'package:get/get.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/dashboard_remote_datasource.dart';
import '../../data/datasources/transaction_remote_datasource.dart';
import '../../data/repositories/dashboard_repository_impl.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../../domain/usecases/get_dashboard_summary_usecase.dart';
import '../../domain/usecases/get_recent_transactions_usecase.dart';
import '../../domain/usecases/get_yearly_expense_usecase.dart';
import '../../domain/usecases/save_transaction_usecase.dart';
import '../controllers/dashboard_controller.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    // Data contoh (ringkasan & grafik tahunan): ganti saat endpoint tersedia
    Get.lazyPut<DashboardRemoteDataSource>(() => DashboardMockDataSource());

    // Data asli dari backend
    Get.lazyPut<TransactionRemoteDataSource>(
      () => TransactionRemoteDataSourceImpl(Get.find<DioClient>().dio),
    );

    Get.lazyPut<DashboardRepository>(
      () => DashboardRepositoryImpl(
        dashboardRemote: Get.find<DashboardRemoteDataSource>(),
        transactionRemote: Get.find<TransactionRemoteDataSource>(),
      ),
    );

    Get.lazyPut(() => GetDashboardSummaryUseCase(Get.find<DashboardRepository>()));
    Get.lazyPut(() => GetYearlyExpenseUseCase(Get.find<DashboardRepository>()));
    Get.lazyPut(() => GetRecentTransactionsUseCase(Get.find<DashboardRepository>()));
    Get.lazyPut(() => SaveTransactionUseCase(Get.find<DashboardRepository>()));

    Get.lazyPut(
      () => DashboardController(
        Get.find<GetDashboardSummaryUseCase>(),
        Get.find<GetYearlyExpenseUseCase>(),
        Get.find<GetRecentTransactionsUseCase>(),
        Get.find<SaveTransactionUseCase>(),
      ),
    );
  }
}