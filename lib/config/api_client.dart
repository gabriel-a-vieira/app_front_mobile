import 'package:schedule_app_front/config/api_config.dart';
import 'package:schedule_app_front/storage/token_storage.dart';
import 'package:schedule_app_front/utils/auth_session.dart';
import 'package:dio/dio.dart';

/// Shared, authenticated [Dio] client.
///
/// Every service used to build its own bare `Dio()` and repeat
/// `Options(headers: {'Authorization': 'Bearer $token'})` by hand on each
/// request. Services that don't receive an explicit [Dio] override now get
/// this one instead, which attaches the stored access token automatically.
class ApiClient {
  ApiClient._();

  static final TokenStorage _tokenStorage = TokenStorage();

  static final Dio dio = Dio(BaseOptions(baseUrl: ApiConfig.baseUrl))
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.getAccessToken();

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            await AuthSession.invalidate();
          }

          handler.next(error);
        },
      ),
    );
}
