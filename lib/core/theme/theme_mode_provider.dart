import 'package:material_ui/material_ui.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_mode_provider.g.dart';

/// Maps a persisted [ThemePreference] to Flutter's [ThemeMode].
ThemeMode themePreferenceToThemeMode(ThemePreference preference) {
  return switch (preference) {
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
    ThemePreference.system => ThemeMode.system,
  };
}

/// Maps Flutter's [ThemeMode] back to PlanB's persisted [ThemePreference].
ThemePreference themeModeToThemePreference(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.light => ThemePreference.light,
    ThemeMode.dark => ThemePreference.dark,
    ThemeMode.system => ThemePreference.system,
  };
}

/// Holds the active app [ThemeMode], defaulting to [ThemeMode.system].
///
/// Updated immediately by Settings -> Appearance and kept in sync with
/// `profiles.theme` via [profileThemeSyncProvider].
@Riverpod(keepAlive: true)
class ThemeModeController extends _$ThemeModeController {
  @override
  ThemeMode build() => ThemeMode.system;

  void setThemeMode(ThemeMode mode) {
    if (state == mode) return;
    state = mode;
  }

  void setThemePreference(ThemePreference preference) {
    setThemeMode(themePreferenceToThemeMode(preference));
  }
}

/// Synchronizes `profiles.theme` from local PowerSync SQLite into
/// [themeModeControllerProvider] so startup and cross-device theme updates
/// apply automatically without blocking standalone `setThemeMode` usage.
@Riverpod(keepAlive: true)
void profileThemeSync(Ref ref) {
  ref.listen<AsyncValue<ProfileModel?>>(currentProfileProvider, (
    previous,
    next,
  ) {
    final profile = next.asData?.value;
    if (profile == null) return;
    ref
        .read(themeModeControllerProvider.notifier)
        .setThemePreference(profile.theme);
  }, fireImmediately: true);
}
