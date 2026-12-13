import 'package:flutter/foundation.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'supabase_client_provider.g.dart';

bool _supabaseInitialized = false;

/// Whether [Supabase.initialize] has completed successfully in this process.
bool get isSupabaseInitialized => _supabaseInitialized;

/// Initializes Supabase if [config] has non-placeholder `SUPABASE_URL` and
/// `SUPABASE_ANON_KEY`.
///
/// Safe to skip in widget tests or unconfigured local runs without throwing.
Future<void> initializeSupabaseIfConfigured(AppConfig config) async {
  if (_supabaseInitialized || !config.hasSupabaseConfig) {
    return;
  }

  await Supabase.initialize(
    url: config.supabaseUrl,
    publishableKey: config.supabaseAnonKey,
    debug: kDebugMode,
  );
  _supabaseInitialized = true;
}

/// Provides the active [SupabaseClient], or `null` when Supabase is not
/// configured/initialized (e.g., in isolated widget tests).
@Riverpod(keepAlive: true)
SupabaseClient? supabaseClient(Ref ref) {
  if (!_supabaseInitialized) {
    return null;
  }
  return Supabase.instance.client;
}
