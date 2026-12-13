import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:planb/core/db/supabase_client_provider.dart';
import 'package:planb/core/monitoring/sentry_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }

  final config = AppConfig.fromEnvironment();
  await initializeSupabaseIfConfigured(config);

  await runWithSentry(
    config: config,
    appRunner: () => runApp(const ProviderScope(child: PlanBApp())),
  );
}
