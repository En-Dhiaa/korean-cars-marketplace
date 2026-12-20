import 'package:shared_preferences/shared_preferences.dart';

class AdminSupabaseConfig {
  static const String envSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String envSupabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static String _runtimeUrl = envSupabaseUrl;
  static String _runtimeAnonKey = envSupabaseAnonKey;

  static String get supabaseUrl => _runtimeUrl.trim();
  static String get supabaseAnonKey => _runtimeAnonKey.trim();

  static bool get isConfigured =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.length > 20;

  static Future<void> loadSavedConnectionOverrides() async {
    if (envSupabaseUrl.isNotEmpty && envSupabaseAnonKey.isNotEmpty) {
      _runtimeUrl = envSupabaseUrl;
      _runtimeAnonKey = envSupabaseAnonKey;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _runtimeUrl = prefs.getString('koryana_supabase_url') ?? envSupabaseUrl;
    _runtimeAnonKey =
        prefs.getString('koryana_supabase_anon_key') ?? envSupabaseAnonKey;
  }

  static Future<void> saveConnectionOverrides(
    String url,
    String anonKey,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    _runtimeUrl = url.trim();
    _runtimeAnonKey = anonKey.trim();
    await prefs.setString('koryana_supabase_url', _runtimeUrl);
    await prefs.setString('koryana_supabase_anon_key', _runtimeAnonKey);
  }
}
