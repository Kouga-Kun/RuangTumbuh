import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  ApiException(this.message, {this.statusCode, this.errors});

  String? firstFieldError() {
    if (errors == null || errors!.isEmpty) return null;
    for (final value in errors!.values) {
      if (value is List && value.isNotEmpty) {
        return value.first.toString();
      }
      if (value is String && value.isNotEmpty) {
        return value;
      }
    }
    return null;
  }

  @override
  String toString() => firstFieldError() ?? message;
}

class ApiClient {
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      // Allow same-origin relative paths (e.g. `--dart-define=API_BASE_URL=/api/v1`)
      // so single-link hosting / Cloudflare Tunnel works on any host without rebuilding.
      if (_configuredBaseUrl.startsWith('/') && kIsWeb && Uri.base.hasScheme && Uri.base.host.isNotEmpty) {
        return '${Uri.base.origin}$_configuredBaseUrl';
      }
      return _configuredBaseUrl;
    }
    if (kIsWeb && Uri.base.host.isNotEmpty) {
      return '${Uri.base.scheme}://${Uri.base.host}:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  late final Dio dio;
  String? _token;
  void Function()? onUnauthorized;

  ApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_token != null && _token!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401 &&
              !error.requestOptions.path.contains('/auth/login')) {
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  void setToken(String? token) {
    _token = token;
  }

  String? get token => _token;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final res = await dio.get(path, queryParameters: queryParameters);
      return _normalizeResponse(res);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    dynamic data,
    Options? options,
  }) async {
    try {
      final res = await dio.post(path, data: data, options: options);
      return _normalizeResponse(res);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    dynamic data,
  }) async {
    try {
      final res = await dio.put(path, data: data);
      return _normalizeResponse(res);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    dynamic data,
  }) async {
    try {
      final res = await dio.patch(path, data: data);
      return _normalizeResponse(res);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final res = await dio.delete(path);
      return _normalizeResponse(res);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Map<String, dynamic> _normalizeResponse(Response<dynamic> res) {
    if (res.data is Map<String, dynamic>) {
      return res.data as Map<String, dynamic>;
    }
    return {'success': true, 'data': res.data};
  }

  ApiException _handleError(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;

    if (status == 429) {
      final serverMsg = (data is Map<String, dynamic>) ? data['message']?.toString() : null;
      final friendly = (serverMsg != null && serverMsg.isNotEmpty && serverMsg != 'Too Many Requests.')
          ? serverMsg
          : 'Terlalu banyak percobaan dalam waktu singkat. Silakan tunggu 1 menit lalu coba kembali.';
      return ApiException(friendly, statusCode: status);
    }

    if (data is Map<String, dynamic>) {
      final message = data['message']?.toString() ?? 'Permintaan gagal diproses.';
      final errors = data['errors'] is Map<String, dynamic>
          ? data['errors'] as Map<String, dynamic>
          : null;
      return ApiException(message, statusCode: status, errors: errors);
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return ApiException(
        'Tidak dapat terhubung ke server RuangTumbuh ($baseUrl). Pastikan backend Laravel sedang berjalan.',
        statusCode: status,
      );
    }

    return ApiException(
      e.message ?? 'Terjadi kesalahan jaringan. Silakan coba kembali.',
      statusCode: status,
    );
  }
}
