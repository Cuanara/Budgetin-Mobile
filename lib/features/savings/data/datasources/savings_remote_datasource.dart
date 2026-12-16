import '../models/savings_model.dart';

abstract class SavingsRemoteDataSource {
  Future<SavingsOverviewModel> getOverview();

  Future<String> addTarget(
    String name,
    int? target, {
    DateTime? targetDate,
  });

  Future<void> addWishlistTarget({
    required String id,
    required String name,
    required int target,
    required int saved,
    String? link,
  });
}