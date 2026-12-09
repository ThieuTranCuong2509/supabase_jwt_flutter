import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_jwt_flutter/config/supabase_config.dart';
import 'package:supabase_jwt_flutter/network/supabase_dio_client.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this.onFetch);

  final ResponseBody Function(RequestOptions options, int callCount) onFetch;
  final List<Map<String, dynamic>> recordedHeaders = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    recordedHeaders.add(Map<String, dynamic>.from(options.headers));
    return onFetch(options, recordedHeaders.length);
  }
}

void main() {
  group('SupabaseAuthInterceptor', () {
    test('attaches apikey and Authorization Bearer token on request', () async {
      final dio = Dio(BaseOptions(baseUrl: SupabaseConfig.supabaseUrl));
      final adapter = _FakeHttpAdapter((options, _) {
        return ResponseBody.fromString(
          jsonEncode({'ok': true}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      dio.httpClientAdapter = adapter;
      dio.interceptors.add(
        SupabaseAuthInterceptor(
          dio: dio,
          tokenProvider: () => 'initial-jwt-token',
        ),
      );

      final response = await dio.get<Map<String, dynamic>>('/auth/v1/user');

      expect(response.statusCode, 200);
      expect(adapter.recordedHeaders, hasLength(1));
      final headers = adapter.recordedHeaders.first;
      expect(headers['apikey'], SupabaseConfig.supabasePublishableKey);
      expect(headers['Authorization'], 'Bearer initial-jwt-token');
    });

    test('refreshes token once on 401 and retries request with new token',
        () async {
      final dio = Dio(BaseOptions(baseUrl: SupabaseConfig.supabaseUrl));
      String currentToken = 'expired-jwt';
      int refreshCalls = 0;

      final adapter = _FakeHttpAdapter((options, callCount) {
        if (callCount == 1) {
          return ResponseBody.fromString(
            jsonEncode({'message': 'JWT expired'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode({'id': 'user-123'}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      dio.httpClientAdapter = adapter;
      dio.interceptors.add(
        SupabaseAuthInterceptor(
          dio: dio,
          tokenProvider: () => currentToken,
          refreshTokenCallback: () async {
            refreshCalls++;
            currentToken = 'fresh-jwt-token';
            return currentToken;
          },
        ),
      );

      final response = await dio.get<Map<String, dynamic>>('/auth/v1/user');

      expect(response.statusCode, 200);
      expect(response.data?['id'], 'user-123');
      expect(refreshCalls, 1);
      expect(adapter.recordedHeaders, hasLength(2));
      expect(
        adapter.recordedHeaders[0]['Authorization'],
        'Bearer expired-jwt',
      );
      expect(
        adapter.recordedHeaders[1]['Authorization'],
        'Bearer fresh-jwt-token',
      );
    });
  });
}
