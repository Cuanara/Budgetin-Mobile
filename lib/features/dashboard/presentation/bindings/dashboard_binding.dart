import 'package:budgetin_mobile/core/network/dio_client.dart';
import 'package:budgetin_mobile/features/budget/presentation/bindings/budget_binding.dart';
import 'package:get/get.dart';

import '../../data/datasources/dashboard_remote_datasource.dart';
import '../../data/repositories/dashboard_repository_impl.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../../domain/usecases/get_dashboard_summary_usecase.dart';
import '../../domain/usecases/get_yearly_expense_usecase.dart';
import '../controllers/dashboard_controller.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    // Daftarkan controller dan dependency Budget agar bisa dipakai Dashboard.
    BudgetBinding().dependencies();

    Get.lazyPut<DashboardRemoteDataSource>(
      () => DashboardRemoteDataSourceImpl(Get.find<DioClient>().dio),
    );

    Get.lazyPut<DashboardRepository>(
      () => DashboardRepositoryImpl(
        dashboardRemote: Get.find<DashboardRemoteDataSource>(),
      ),
    );

    Get.lazyPut(
      () => GetDashboardSummaryUseCase(Get.find<DashboardRepository>()),
    );

    Get.lazyPut(
      () => GetYearlyExpenseUseCase(Get.find<DashboardRepository>()),
    );

    Get.lazyPut(
      () => DashboardController(
        Get.find<GetDashboardSummaryUseCase>(),
        Get.find<GetYearlyExpenseUseCase>(),
      ),
    );
  }
}