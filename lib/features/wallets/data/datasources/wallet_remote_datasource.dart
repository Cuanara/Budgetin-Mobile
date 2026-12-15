import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../models/wallet_model.dart';

abstract class WalletRemoteDataSource {
  Future<List<WalletModel>> getWallets();

  Future<WalletModel> createWallet(String name);
}

class WalletRemoteDataSourceImpl implements WalletRemoteDataSource {
  WalletRemoteDataSourceImpl(this.dio);

  final Dio dio;

  @override
  Future<List<WalletModel>> getWallets() async {
    try {
      final response = await dio.get(ApiEndpoint.wallets);

      final data = response.data['data'];

      if (data is! List) {
        throw const FormatException(
          'Respons wallet bukan berupa daftar JSON.',
        );
      }

      return data
          .map(
            (item) => WalletModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<WalletModel> createWallet(String name) async {
    try {
      final response = await dio.post(
        ApiEndpoint.wallets,
        data: {'name': name},
      );

      final data = response.data['data'];

      if (data is! Map) {
        throw const FormatException(
          'Respons pembuatan wallet tidak valid.',
        );
      }

      return WalletModel.fromJson(
        Map<String, dynamic>.from(data),
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}