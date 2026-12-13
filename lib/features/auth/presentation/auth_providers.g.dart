// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the active [AuthRepository] backed by Supabase when configured, or
/// [UnconfiguredAuthRepository] otherwise.

@ProviderFor(authRepository)
final authRepositoryProvider = AuthRepositoryProvider._();

/// Provides the active [AuthRepository] backed by Supabase when configured, or
/// [UnconfiguredAuthRepository] otherwise.

final class AuthRepositoryProvider
    extends $FunctionalProvider<AuthRepository, AuthRepository, AuthRepository>
    with $Provider<AuthRepository> {
  /// Provides the active [AuthRepository] backed by Supabase when configured, or
  /// [UnconfiguredAuthRepository] otherwise.
  AuthRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRepositoryHash();

  @$internal
  @override
  $ProviderElement<AuthRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRepository create(Ref ref) {
    return authRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRepository>(value),
    );
  }
}

String _$authRepositoryHash() => r'1a211e5f3ba9941c38f516c712bf50c107701442';

/// Live stream of the signed-in [AuthUser], or `null` when signed out.

@ProviderFor(authUserStream)
final authUserStreamProvider = AuthUserStreamProvider._();

/// Live stream of the signed-in [AuthUser], or `null` when signed out.

final class AuthUserStreamProvider
    extends
        $FunctionalProvider<AsyncValue<AuthUser?>, AuthUser?, Stream<AuthUser?>>
    with $FutureModifier<AuthUser?>, $StreamProvider<AuthUser?> {
  /// Live stream of the signed-in [AuthUser], or `null` when signed out.
  AuthUserStreamProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authUserStreamProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authUserStreamHash();

  @$internal
  @override
  $StreamProviderElement<AuthUser?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<AuthUser?> create(Ref ref) {
    return authUserStream(ref);
  }
}

String _$authUserStreamHash() => r'976edec36a6fe249b80b5ebd02c6d322bfa29e68';

/// Synchronizes PowerSync's local SQLite database lifecycle with auth changes:
/// opens & connects after sign-in, and calls `disconnectAndClear()` on
/// sign-out or user switch.

@ProviderFor(authDatabaseLifecycle)
final authDatabaseLifecycleProvider = AuthDatabaseLifecycleProvider._();

/// Synchronizes PowerSync's local SQLite database lifecycle with auth changes:
/// opens & connects after sign-in, and calls `disconnectAndClear()` on
/// sign-out or user switch.

final class AuthDatabaseLifecycleProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Synchronizes PowerSync's local SQLite database lifecycle with auth changes:
  /// opens & connects after sign-in, and calls `disconnectAndClear()` on
  /// sign-out or user switch.
  AuthDatabaseLifecycleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authDatabaseLifecycleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authDatabaseLifecycleHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return authDatabaseLifecycle(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$authDatabaseLifecycleHash() =>
    r'1bb567e52b4537adc6cb33c83cb342aa2f1df25b';

/// Watches the active user's `profiles` row from local SQLite.

@ProviderFor(currentProfile)
final currentProfileProvider = CurrentProfileProvider._();

/// Watches the active user's `profiles` row from local SQLite.

final class CurrentProfileProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProfileModel?>,
          ProfileModel?,
          Stream<ProfileModel?>
        >
    with $FutureModifier<ProfileModel?>, $StreamProvider<ProfileModel?> {
  /// Watches the active user's `profiles` row from local SQLite.
  CurrentProfileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentProfileProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentProfileHash();

  @$internal
  @override
  $StreamProviderElement<ProfileModel?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<ProfileModel?> create(Ref ref) {
    return currentProfile(ref);
  }
}

String _$currentProfileHash() => r'43b1fca733d465514e7a9f1a62c4437e2c0bb5a7';

/// Combined auth + onboarding route state consumed by `go_router`.

@ProviderFor(authRouteState)
final authRouteStateProvider = AuthRouteStateProvider._();

/// Combined auth + onboarding route state consumed by `go_router`.

final class AuthRouteStateProvider
    extends $FunctionalProvider<AuthRouteState, AuthRouteState, AuthRouteState>
    with $Provider<AuthRouteState> {
  /// Combined auth + onboarding route state consumed by `go_router`.
  AuthRouteStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRouteStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRouteStateHash();

  @$internal
  @override
  $ProviderElement<AuthRouteState> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRouteState create(Ref ref) {
    return authRouteState(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRouteState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRouteState>(value),
    );
  }
}

String _$authRouteStateHash() => r'aab75f29336c86c63b01eea452a5e999fd1b1686';

/// Coordinates Google/Apple sign-in, calm error/cancel handling, and sign-out
/// with local PowerSync database clearing.

@ProviderFor(AuthController)
final authControllerProvider = AuthControllerProvider._();

/// Coordinates Google/Apple sign-in, calm error/cancel handling, and sign-out
/// with local PowerSync database clearing.
final class AuthControllerProvider
    extends $NotifierProvider<AuthController, AuthActionState> {
  /// Coordinates Google/Apple sign-in, calm error/cancel handling, and sign-out
  /// with local PowerSync database clearing.
  AuthControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authControllerHash();

  @$internal
  @override
  AuthController create() => AuthController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthActionState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthActionState>(value),
    );
  }
}

String _$authControllerHash() => r'e2de49e00d34611ab85911dca28744e7b572f50f';

/// Coordinates Google/Apple sign-in, calm error/cancel handling, and sign-out
/// with local PowerSync database clearing.

abstract class _$AuthController extends $Notifier<AuthActionState> {
  AuthActionState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AuthActionState, AuthActionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AuthActionState, AuthActionState>,
              AuthActionState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
