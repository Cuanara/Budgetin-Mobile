import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/budget_local_datasource.dart';
import '../../data/datasources/budget_remote_datasource.dart';
import '../../data/repositories/budget_repository_impl.dart';
import '../../domain/repositories/budget_repository.dart';
import '../../domain/usecases/add_budget_category_usecase.dart';
import '../../domain/usecases/delete_budget_category_usecase.dart';
import '../../domain/usecases/get_budget_usecase.dart';
import '../../domain/usecases/update_income_usecase.dart';
import '../controllers/budget_controller.dart';

class BudgetBinding extends Bindings {
  @override
  void dependencies() {
    // Slicing: data lokal. Saat fetching, ganti ke BudgetRemoteDataSourceImpl.
    Get.lazyPut<BudgetRemoteDataSource>(
      () => BudgetLocalDataSource(Get.find<SharedPreferences>()),
      fenix: true,
    );
    Get.lazyPut<BudgetRepository>(
      () => BudgetRepositoryImpl(Get.find<BudgetRemoteDataSource>()),
      fenix: true,
    );
    Get.lazyPut(() => GetBudgetUseCase(Get.find<BudgetRepository>()), fenix: true);
    Get.lazyPut(
      () => UpdateIncomeUseCase(Get.find<BudgetRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => AddBudgetCategoryUseCase(Get.find<BudgetRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => DeleteBudgetCategoryUseCase(Get.find<BudgetRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => BudgetController(
        Get.find<GetBudgetUseCase>(),
        Get.find<UpdateIncomeUseCase>(),
        Get.find<AddBudgetCategoryUseCase>(),
        Get.find<DeleteBudgetCategoryUseCase>(),
      ),
      fenix: true,
    );
  }
}