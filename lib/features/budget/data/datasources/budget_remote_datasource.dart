import '../../domain/entities/add_category_input.dart';
import '../models/budget_model.dart';

abstract class BudgetRemoteDataSource {
  Future<BudgetOverviewModel> getOverview();
  Future<void> updateIncome(int income);
  Future<void> addCategory(AddCategoryInput input);
  Future<void> deleteCategory(String id);
}

// TODO: BudgetRemoteDataSourceImpl (Dio) dibuat saat endpoint budget siap.