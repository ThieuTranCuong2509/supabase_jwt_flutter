/// Public Supabase configuration for project `miasxiclovrfrpedsfic`.
///
/// Only public/client-safe values are stored here. Never embed
/// `service_role` keys or the legacy JWT secret in a Flutter client app.
class SupabaseConfig {
  static const String projectRef = 'miasxiclovrfrpedsfic';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://miasxiclovrfrpedsfic.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1pYXN4aWNsb3ZyZnJwZWRzZmljIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY3OTk1MTksImV4cCI6MjExMjM3NTUxOX0.2kjCrChimYN5u0iPDmmrDtXZ5wbq6E6xvJ5OZvf9kwc',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_gYGorWGORWUha80WJX09-Q_dJiBflc3',
  );

  static const String jwksUrl =
      '$supabaseUrl/auth/v1/.well-known/jwks.json';

  static const String expectedJwtKeyId =
      '39251b74-75c3-4770-98b3-c274bc89bf8d';
}
