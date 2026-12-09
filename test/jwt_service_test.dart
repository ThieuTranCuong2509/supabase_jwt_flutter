import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_jwt_flutter/config/supabase_config.dart';
import 'package:supabase_jwt_flutter/services/jwt_service.dart';

void main() {
  group('JwtService.decode', () {
    test('decodes Supabase anon JWT header and payload', () {
      final decoded = JwtService.decode(SupabaseConfig.supabaseAnonKey);

      expect(decoded.algorithm, 'HS256');
      expect(decoded.issuer, 'supabase');
      expect(decoded.role, 'anon');
      expect(decoded.payload['ref'], SupabaseConfig.projectRef);
      expect(decoded.issuedAt, isNotNull);
      expect(decoded.expiresAt, isNotNull);
      expect(decoded.isExpired, isFalse);
    });

    test('throws FormatException for malformed token', () {
      expect(
        () => JwtService.decode('not-a-jwt'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
