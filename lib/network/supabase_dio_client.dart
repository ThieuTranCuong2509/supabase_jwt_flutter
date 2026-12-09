import 'dart:async';

import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Dio interceptor that injects Supabase `apikey` and `Authorization: Bearer <jwt>`
/// on every outgoing request, and automatically refreshes the session + retries
/// once when receiving HTTP 401 Unauthorized.
class SupabaseAuthInterceptor extends Interceptor {
  SupabaseAuthInterceptor({
    required this.dio,
    String? Function()? tokenProvider,
    Future<String?> Function()? refreshTokenCallback,
  })  : _tokenProvider = tokenProvider ?? _defaultTokenProvider,
        _refreshTokenCallback =
            refreshTokenCallback ?? _defaultRefreshTokenCallback;

  final Dio dio;
  final String? Function() _tokenProvider;
  final Future<String?> Function() _refreshTokenCallback;

  static const _retriedKey = '_supabase_auth_retried';
  Completer<String?>? _refreshCompleter;

  static String? _defaultTokenProvider() {
    return Supabase.instance.client.auth.currentSession?.accessToken;
  }

  static Future<String?> _defaultRefreshTokenCallback() async {
    final response = await Supabase.instance.client.auth.refreshSession();
    return response.session?.accessToken;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers.putIfAbsent(
      'apikey',
      () => SupabaseConfig.supabasePublishableKey,
    );

    final token = _tokenProvider();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final alreadyRetried = err.requestOptions.extra[_retriedKey] == true;

    if (statusCode != 401 || alreadyRetried) {
      handler.next(err);
      return;
    }

    try {
      final newToken = await _refreshSingleFlight();
      if (newToken == null || newToken.isEmpty) {
        handler.next(err);
        return;
      }

      final retryOptions = err.requestOptions;
      retryOptions.extra[_retriedKey] = true;
      retryOptions.headers['Authorization'] = 'Bearer $newToken';

      final response = await dio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } catch (_) {
      handler.next(err);
    }
  }

  Future<String?> _refreshSingleFlight() async {
    final inFlight = _refreshCompleter;
    if (inFlight != null) {
      return inFlight.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;
    try {
      final newToken = await _refreshTokenCallback();
      completer.complete(newToken);
      return newToken;
    } catch (e, st) {
      completer.completeError(e, st);
      rethrow;
    } finally {
      _refreshCompleter = null;
    }
  }
}

/// Singleton Dio client pre-configured for the Supabase project with
/// [SupabaseAuthInterceptor].
class SupabaseDioClient {
  SupabaseDioClient._() {
    dio = Dio(
      BaseOptions(
        baseUrl: SupabaseConfig.supabaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
    dio.interceptors.add(SupabaseAuthInterceptor(dio: dio));
  }

  static final SupabaseDioClient instance = SupabaseDioClient._();

  late final Dio dio;

  /// Calls `GET /auth/v1/user` via Dio so the interceptor attaches the
  /// current JWT `access_token` and automatically refreshes on 401.
  Future<Map<String, dynamic>> fetchCurrentUser() async {
    final response = await dio.get<Map<String, dynamic>>('/auth/v1/user');
    return response.data ?? <String, dynamic>{};
  }
}
