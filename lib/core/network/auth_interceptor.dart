import 'package:dio/dio.dart';

import '../../features/auth/data/datasources/auth_token_storage.dart';
import '../constants/api_constants.dart';

/// Adds the Bearer token to requests and, on a 401, gets a new token and
/// retries the original request.
///
/// The app often has several requests in the air at once (the dashboard
/// loads doses, medicines, notifications ... together). When the access
/// token runs out they all fail with 401 at the same moment, but the refresh
/// token can be used only once: so they share ONE refresh instead of each
/// asking for their own. (Each asking for its own is how users used to be
/// signed out about an hour after signing in.)
class AuthInterceptor extends Interceptor {
  final AuthTokenStorage tokenStorage;
  final Dio dio;

  /// For tests; a bare Dio (no interceptors) so a refresh can never loop.
  final Dio? refreshDio;

  AuthInterceptor({
    required this.tokenStorage,
    required this.dio,
    this.refreshDio,
  });

  late final Dio _refreshDio = refreshDio ??
      Dio(BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
      ));

  static const _noBearer = [
    ApiConstants.login,
    ApiConstants.register,
    ApiConstants.googleLogin,
    ApiConstants.refresh,
    ApiConstants.forgotPassword,
    ApiConstants.verifyResetCode,
    ApiConstants.resetPassword,
  ];
  static const _noRefresh = [..._noBearer, ApiConstants.logout];

  /// The refresh in progress, shared by every request that needs it.
  Future<String?>? _refreshing;

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_noBearer.contains(options.path)) {
      final token = await tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    final shouldTryRefresh = err.response?.statusCode == 401 &&
        !_noRefresh.contains(req.path) &&
        req.extra['retried'] != true;

    if (!shouldTryRefresh) {
      handler.next(err);
      return;
    }

    // Another request may have refreshed already while this one was on its
    // way: then the stored token is newer than the one this request used.
    final usedToken = (req.headers['Authorization'] as String?)
        ?.replaceFirst('Bearer ', '');
    var token = await tokenStorage.readAccessToken();
    if (token == null || token.isEmpty || token == usedToken) {
      token = await (_refreshing ??= _refresh().whenComplete(() {
        _refreshing = null;
      }));
    }
    if (token == null) {
      handler.next(err);
      return;
    }

    try {
      req.extra['retried'] = true;
      req.headers['Authorization'] = 'Bearer $token';
      handler.resolve(await dio.fetch(req));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Gets new tokens and returns the new access token; null if that was not
  /// possible.
  ///
  /// The session is ended only when the server says the refresh token is no
  /// longer good. Having no internet, or the server being asleep, is not a
  /// reason to sign someone out: the next request simply tries again.
  Future<String?> _refresh() async {
    final refreshToken = await tokenStorage.readRefreshToken();
    if (refreshToken == null) return null;
    try {
      final res = await _refreshDio.post(
        ApiConstants.refresh,
        data: {'refresh_token': refreshToken},
      );
      final data = res.data as Map<String, dynamic>;
      final newAccess = data['access_token'] as String;
      await tokenStorage.updateTokens(
          access: newAccess, refresh: data['refresh_token'] as String);
      return newAccess;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) await tokenStorage.clear();
      return null;
    } catch (_) {
      return null;
    }
  }
}
