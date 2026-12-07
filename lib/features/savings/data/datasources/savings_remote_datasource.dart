import '../models/savings_model.dart';

abstract class SavingsRemoteDataSource {
  Future<SavingsOverviewModel> getOverview();
  Future<String> addTarget(String name, int? target);
  Future<void> deposit(String targetId, int amount);
  Future<void> addWishlistTarget({
    required String id,
    required String name,
    required int target,
    required int saved,
    String? link,
  });
}

// TODO: SavingsRemoteDataSourceImpl (Dio) dibuat saat endpoint tabungan siap.