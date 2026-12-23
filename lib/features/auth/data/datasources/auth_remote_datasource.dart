import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:budgetin_mobile/core/config/api_endpoint.dart';
import 'package:budgetin_mobile/core/network/dio_error_mapper.dart';
import 'package:flutter/material.dart';

import '../models/auth_response_model.dart';

abstract class AuthRemoteDataSource {
  Future<AuthResponseModel> login(
    String email,
    String password, {
    required bool remember,
  });

  Future<AuthResponseModel> loginGoogle(String idToken, {bool remember = true});

  Future<void> register(String name, String email, String password);

  Future<void> verifyOtp(String email, String otp);

  Future<void> resendOtp(String email);

  Future<void> forgotPassword(String email);

  Future<void> resetPassword({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  });

  Future<AuthResponseModel> refreshToken();

  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this.dio);

  final Dio dio;

  @override
  Future<AuthResponseModel> login(
    String email,
    String password, {
    required bool remember,
  }) async {
    try {
      final response = await dio.post(
        ApiEndpoint.login,
        data: {
          'email': email,
          'password': password,
          'remember': remember,
        },
      );

      return _parse(response.data);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<AuthResponseModel> loginGoogle(
    String idToken, {
    bool remember = true,
  }) async {
    try {
      final response = await dio.post(
        ApiEndpoint.googleLogin,
        data: {'credential': idToken, 'remember': remember},
      );

      return _parse(response.data);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> register(String name, String email, String password) async {
    try {
      await dio.post(
        ApiEndpoint.register,
        data: {
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': password,
        },
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> verifyOtp(String email, String otp) async {
    try {
      await dio.post(ApiEndpoint.verifyOtp, data: {'email': email, 'otp': otp});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> resendOtp(String email) async {
    try {
      await dio.post(ApiEndpoint.resendOtp, data: {'email': email});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> forgotPassword(String email) async {
    try {
      await dio.post(ApiEndpoint.forgotPassword, data: {'email': email.trim()});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      await dio.post(
        ApiEndpoint.resetPassword,
        data: {
          'email': email.trim(),
          'otp': otp.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<AuthResponseModel> refreshToken() async {
    try {
      // baseUrl sudah https://api.budgetin.app/api, jadi '/refresh' -> /api/refresh
      final response = await dio.post(
        '/refresh',
        options: Options(
          headers: {
            'X-Client-Platform': 'mobile',
          },
        ),
      );

      return _parse(response.data);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await dio.post(ApiEndpoint.logout);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  AuthResponseModel _parse(dynamic response) {
    debugPrint('RAW AUTH (${response.runtimeType}): $response');
    dynamic value = response;

    if (value is String) {
      final text = value.trim();

      if (text.isEmpty) {
        throw const FormatException('Body auth kosong.');
      }

      try {
        value = jsonDecode(text);
      } on FormatException {
        throw const FormatException(
          'Body auth bukan JSON valid; server mungkin mengirim teks atau HTML.',
        );
      }
    }

    if (value is String) {
      final inner = value.trim();

      if (inner.startsWith('{') || inner.startsWith('[')) {
        try {
          value = jsonDecode(inner);
        } on FormatException {
          throw const FormatException(
            'Body auth berisi JSON ter-encode ganda yang formatnya tidak valid.',
          );
        }
      }
    }

    if (value is Map) {
      final map = Map<String, dynamic>.from(value);
      final data = map['data'];
      final payload = data is Map ? Map<String, dynamic>.from(data) : map;
      return AuthResponseModel.fromJson(payload);
    }

    throw FormatException(
      'Respons auth bertipe ${value.runtimeType}, bukan objek JSON '
      'yang dibutuhkan AuthResponseModel.',
    );
  }
}