// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme_mode_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Holds the active app [ThemeMode], defaulting to [ThemeMode.system].
///
/// Updated immediately by Settings -> Appearance and kept in sync with
/// `profiles.theme` via [profileThemeSyncProvider].

@ProviderFor(ThemeModeController)
final themeModeControllerProvider = ThemeModeControllerProvider._();

/// Holds the active app [ThemeMode], defaulting to [ThemeMode.system].
///
/// Updated immediately by Settings -> Appearance and kept in sync with
/// `profiles.theme` via [profileThemeSyncProvider].
final class ThemeModeControllerProvider
    extends $NotifierProvider<ThemeModeController, ThemeMode> {
  /// Holds the active app [ThemeMode], defaulting to [ThemeMode.system].
  ///
  /// Updated immediately by Settings -> Appearance and kept in sync with
  /// `profiles.theme` via [profileThemeSyncProvider].
  ThemeModeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeModeControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeModeControllerHash();

  @$internal
  @override
  ThemeModeController create() => ThemeModeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeMode>(value),
    );
  }
}

String _$themeModeControllerHash() =>
    r'38b8f2cdfbbc60ab0bc3a5ee2cefb0b0ecdbc74a';

/// Holds the active app [ThemeMode], defaulting to [ThemeMode.system].
///
/// Updated immediately by Settings -> Appearance and kept in sync with
/// `profiles.theme` via [profileThemeSyncProvider].

abstract class _$ThemeModeController extends $Notifier<ThemeMode> {
  ThemeMode build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ThemeMode, ThemeMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThemeMode, ThemeMode>,
              ThemeMode,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Synchronizes `profiles.theme` from local PowerSync SQLite into
/// [themeModeControllerProvider] so startup and cross-device theme updates
/// apply automatically without blocking standalone `setThemeMode` usage.

@ProviderFor(profileThemeSync)
final profileThemeSyncProvider = ProfileThemeSyncProvider._();

/// Synchronizes `profiles.theme` from local PowerSync SQLite into
/// [themeModeControllerProvider] so startup and cross-device theme updates
/// apply automatically without blocking standalone `setThemeMode` usage.

final class ProfileThemeSyncProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Synchronizes `profiles.theme` from local PowerSync SQLite into
  /// [themeModeControllerProvider] so startup and cross-device theme updates
  /// apply automatically without blocking standalone `setThemeMode` usage.
  ProfileThemeSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileThemeSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileThemeSyncHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return profileThemeSync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$profileThemeSyncHash() => r'5e8d25525edd6fcc222b9da236e4b3f0fd38304a';
