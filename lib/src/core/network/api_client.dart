import 'package:dio/dio.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/network/api_exception.dart';
import 'package:sharix_mobile/src/core/network/mock_api_interceptor.dart';
import 'package:sharix_mobile/src/core/storage/secure_storage.dart';

class ApiClient {
  ApiClient({required BuildProfile profile, required SecureAppStorage storage})
    : _profile = profile,
      _storage = storage,
      _baseUrl = profile.backend.baseUrl,
      dio = Dio(
        BaseOptions(
          connectTimeout: profile.backend.connectTimeout,
          receiveTimeout: profile.backend.receiveTimeout,
          headers: const {'Accept': 'application/json'},
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final explicitToken = options.extra['authToken']?.toString().trim();
          final token =
              options.extra['anonymous'] == true
                  ? null
                  : (explicitToken != null && explicitToken.isNotEmpty
                      ? explicitToken
                      : await _storage.readApiToken());
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Token $token';
          }
          handler.next(options);
        },
      ),
    );
    if (profile.development.logHttp) {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            // Never log tokens, passwords, request bodies or response payloads.
            print('[HTTP] ${options.method} ${options.uri}');
            handler.next(options);
          },
          onResponse: (response, handler) {
            print(
              '[HTTP] ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri}',
            );
            handler.next(response);
          },
          onError: (error, handler) {
            print(
              '[HTTP] ERROR ${error.response?.statusCode ?? '-'} ${error.requestOptions.method} ${error.requestOptions.uri}',
            );
            handler.next(error);
          },
        ),
      );
    }
    if (profile.development.mockApi) {
      dio.interceptors.add(MockApiInterceptor(profile));
    }
  }

  final BuildProfile _profile;
  final SecureAppStorage _storage;
  final Dio dio;
  String _baseUrl;

  String get baseUrl => _baseUrl;

  void configureBaseUrl(String value) {
    _baseUrl = value.replaceAll(RegExp(r'/+$'), '');
  }

  String apiUrl(String path) => _join(_baseUrl, _profile.backend.apiPath, path);
  String authUrl(String path) =>
      _join(_baseUrl, _profile.backend.authPath, path);

  Future<T> request<T>(
    String method,
    String url, {
    Object? data,
    Map<String, dynamic>? query,
    bool anonymous = false,
    String? authToken,
    Map<String, dynamic>? headers,
  }) async {
    try {
      final response = await dio.request<T>(
        url,
        data: data,
        queryParameters: query,
        options: Options(
          method: method,
          headers: headers,
          extra: {
            'anonymous': anonymous,
            if (authToken != null && authToken.isNotEmpty)
              'authToken': authToken,
          },
        ),
      );
      return response.data as T;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<int>> requestBytes(
    String method,
    String url, {
    Map<String, dynamic>? query,
    bool anonymous = false,
    String? authToken,
    Map<String, dynamic>? headers,
  }) async {
    try {
      final response = await dio.request<List<int>>(
        url,
        queryParameters: query,
        options: Options(
          method: method,
          responseType: ResponseType.bytes,
          headers: headers,
          extra: {
            'anonymous': anonymous,
            if (authToken != null && authToken.isNotEmpty)
              'authToken': authToken,
          },
        ),
      );
      return response.data ?? const <int>[];
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

String _join(String base, String prefix, String path) {
  String normalize(String value) =>
      '/${value.replaceAll(RegExp(r'^/+|/+$'), '')}';
  final joined =
      '${base.replaceAll(RegExp(r'/+$'), '')}${normalize(prefix)}${normalize(path)}';
  return path.endsWith('/') && !joined.endsWith('/') ? '$joined/' : joined;
}
