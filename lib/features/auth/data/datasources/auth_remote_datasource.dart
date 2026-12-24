import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_error.dart';
import '../models/auth_session_model.dart';

abstract class AuthRemoteDataSource {
  Future<AuthSessionModel> register({
    required String email,
    required String password,
    required String fullName,
  });
  Future<AuthSessionModel> login({
    required String email,
    required String password,
  });
  Future<AuthSessionModel> loginWithGoogle(String firebaseIdToken);
  Future<void> logout(String refreshToken);

  /// Emails a reset code. The server answers the same whether or not the
  /// email has an account.
  Future<void> forgotPassword(String email);

  /// Checks the code without using it up.
  Future<void> verifyResetCode({required String email, required String code});
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  /// Returns new tokens: the old ones stop working.
  Future<AuthSessionModel> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio dio;
  AuthRemoteDataSourceImpl(this.dio);

  @override
  Future<AuthSessionModel> register({
    required String email,
    required String password,
    required String fullName,
  }) =>
      _authenticate(ApiConstants.register, {
        'email': email,
        'password': password,
        'full_name': fullName,
      });

  @override
  Future<AuthSessionModel> login({
    required String email,
    required String password,
  }) =>
      _authenticate(ApiConstants.login, {
        'email': email,
        'password': password,
      });

  @override
  Future<AuthSessionModel> loginWithGoogle(String firebaseIdToken) =>
      _authenticate(ApiConstants.googleLogin, {'id_token': firebaseIdToken});

  @override
  Future<void> logout(String refreshToken) async {
    try {
      await dio
          .post(ApiConstants.logout, data: {'refresh_token': refreshToken});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> forgotPassword(String email) =>
      _post(ApiConstants.forgotPassword, {'email': email});

  @override
  Future<void> verifyResetCode({required String email, required String code}) =>
      _post(ApiConstants.verifyResetCode, {'email': email, 'code': code});

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _post(ApiConstants.resetPassword, {
        'email': email,
        'code': code,
        'new_password': newPassword,
      });

  @override
  Future<AuthSessionModel> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _authenticate(ApiConstants.changePassword, {
        'current_password': currentPassword,
        'new_password': newPassword,
      });

  Future<void> _post(String path, Map<String, dynamic> body) async {
    try {
      await dio.post(path, data: body);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<AuthSessionModel> _authenticate(
      String path, Map<String, dynamic> body) async {
    try {
      final res = await dio.post(path, data: body);
      return AuthSessionModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
