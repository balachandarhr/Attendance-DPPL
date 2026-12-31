import 'package:flutter/services.dart';

/// Public Supabase client settings. Override with --dart-define if needed.
class AppConfig {
  AppConfig._();

  static const String appName = 'DPPL HRMS';
  static const String companyName = 'Devendran Plastic Private Limited';
  static const String loginDomain = 'dpplhrms.local';

  static String supabaseUrl = const String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://nbztouydfouvxkqlzcfb.supabase.co',
  );

  static String supabaseAnonKey = const String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_mf3mvoZlHRo0qhW7JBeYtA_LiOcN2rx',
  );

  static Future<void> load() async {
    try {
      final raw = await rootBundle.loadString('assets/config/supabase.env');
      for (final line in raw.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
        final idx = trimmed.indexOf('=');
        if (idx <= 0) continue;
        final key = trimmed.substring(0, idx).trim();
        final value = trimmed.substring(idx + 1).trim();
        if (key == 'SUPABASE_URL' &&
            const String.fromEnvironment('SUPABASE_URL').isEmpty) {
          supabaseUrl = value;
        }
        if (key == 'SUPABASE_ANON_KEY' &&
            const String.fromEnvironment('SUPABASE_ANON_KEY').isEmpty) {
          supabaseAnonKey = value;
        }
      }
    } catch (_) {
      // Fall back to compiled defaults / dart-define values.
    }
  }

  /// Live app maps a bare username to `<username>@dpplhrms.local`.
  static String loginEmailFor(String usernameOrEmail) {
    final value = usernameOrEmail.trim().toLowerCase();
    if (value.contains('@')) return value;
    return '$value@$loginDomain';
  }

  static String displayLogin(String? email) {
    final value = (email ?? '').trim().toLowerCase();
    if (value.endsWith('@$loginDomain')) {
      return value.substring(0, value.length - loginDomain.length - 1);
    }
    return value;
  }
}
