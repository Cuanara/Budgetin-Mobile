import 'package:budgetin_mobile/features/budget/presentation/controllers/budget_rollover_controller.dart';
import 'package:get/get.dart';

import '../../../../core/network/dio_client.dart';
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
    Get.lazyPut<BudgetRemoteDataSource>(
      () => BudgetRemoteDataSourceImpl(Get.find<DioClient>().dio),
      fenix: true,
    );

    Get.lazyPut<BudgetRepository>(
      () => BudgetRepositoryImpl(Get.find<BudgetRemoteDataSource>()),
      fenix: true,
    );

    Get.lazyPut<GetBudgetUseCase>(
      () => GetBudgetUseCase(Get.find<BudgetRepository>()),
      fenix: true,
    );

    Get.lazyPut<UpdateIncomeUseCase>(
      () => UpdateIncomeUseCase(Get.find<BudgetRepository>()),
      fenix: true,
    );

    Get.lazyPut<AddBudgetCategoryUseCase>(
      () => AddBudgetCategoryUseCase(Get.find<BudgetRepository>()),
      fenix: true,
    );

    Get.lazyPut<DeleteBudgetCategoryUseCase>(
      () => DeleteBudgetCategoryUseCase(Get.find<BudgetRepository>()),
      fenix: true,
    );

    Get.lazyPut<BudgetRolloverController>(
      () => BudgetRolloverController(Get.find<BudgetRepository>()),
      fenix: true,
    );

    Get.lazyPut<BudgetController>(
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
