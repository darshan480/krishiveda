/// Environment-driven Supabase free-tier configuration for KRISHIVEDA.
///
/// Provide values at run/build time via `--dart-define`:
/// ```
/// flutter run \
///   --dart-define=SUPABASE_URL=https://your-project.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=your-publishable-or-anon-key
/// ```
///
/// Never pass or embed a Supabase `service_role` key in this client app.
class SupabaseConfig {
  const SupabaseConfig({
    required this.url,
    required this.anonKey,
  });

  /// Loads configuration from compile-time `--dart-define` variables.
  factory SupabaseConfig.fromEnvironment() {
    const String url = String.fromEnvironment('SUPABASE_URL');
    const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    const String publishableKey =
        String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

    return SupabaseConfig(
      url: url.trim(),
      anonKey: anonKey.trim().isNotEmpty ? anonKey.trim() : publishableKey.trim(),
    );
  }

  /// Supabase project HTTPS endpoint (e.g. `https://<ref>.supabase.co`).
  final String url;

  /// Public client-side anon or publishable key.
  final String anonKey;

  /// Returns true when both URL and public key are present and plausibly valid.
  bool get isConfigured {
    if (url.isEmpty || anonKey.isEmpty) {
      return false;
    }
    final Uri? parsed = Uri.tryParse(url);
    return parsed != null &&
        parsed.hasScheme &&
        (parsed.scheme == 'https' || parsed.scheme == 'http') &&
        parsed.host.isNotEmpty;
  }

  /// User-facing explanation when credentials are missing.
  String get missingConfigMessage =>
      'Supabase authentication is not configured for this build. '
      'Provide SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define.';
}
