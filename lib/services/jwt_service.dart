import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/supabase_config.dart';

class JwtTokenDetails {
  const JwtTokenDetails({
    required this.raw,
    required this.header,
    required this.payload,
  });

  final String raw;
  final Map<String, dynamic> header;
  final Map<String, dynamic> payload;

  String? get algorithm => header['alg']?.toString();
  String? get keyId => header['kid']?.toString();
  String? get issuer => payload['iss']?.toString();
  String? get subject => payload['sub']?.toString();
  String? get role => payload['role']?.toString();
  String? get email => payload['email']?.toString();

  DateTime? get issuedAt => _fromEpochSeconds(payload['iat']);
  DateTime? get expiresAt => _fromEpochSeconds(payload['exp']);

  bool get isExpired {
    final exp = expiresAt;
    if (exp == null) return false;
    return DateTime.now().toUtc().isAfter(exp.toUtc());
  }

  Duration? get remainingTime {
    final exp = expiresAt;
    if (exp == null) return null;
    return exp.toUtc().difference(DateTime.now().toUtc());
  }

  static DateTime? _fromEpochSeconds(dynamic value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(
        value.toInt() * 1000,
        isUtc: true,
      );
    }
    return null;
  }
}

class JwtService {
  /// Decodes a JWT string into its header and payload without verifying
  /// the signature. Throws [FormatException] if the token is malformed.
  static JwtTokenDetails decode(String token) {
    final parts = token.trim().split('.');
    if (parts.length != 3) {
      throw const FormatException('JWT must contain exactly 3 segments.');
    }

    final header = _decodeSegment(parts[0], 'header');
    final payload = _decodeSegment(parts[1], 'payload');

    return JwtTokenDetails(
      raw: token,
      header: header,
      payload: payload,
    );
  }

  static Map<String, dynamic> _decodeSegment(String segment, String label) {
    final normalized = base64Url.normalize(segment);
    final bytes = base64Url.decode(normalized);
    final jsonString = utf8.decode(bytes);
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('JWT $label is not a JSON object.');
    }
    return decoded;
  }

  /// Fetches the public JWKS document from Supabase Auth.
  static Future<Map<String, dynamic>> fetchJwks({
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient.get(Uri.parse(SupabaseConfig.jwksUrl));
      if (response.statusCode != 200) {
        throw Exception(
          'Failed to fetch JWKS (${response.statusCode}): ${response.body}',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('JWKS response is not a JSON object.');
      }
      return decoded;
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }
  }
}
