import 'dart:async';

import 'package:meta/meta.dart';
import 'package:planb/core/config/app_config_provider.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/supabase_client_provider.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/features/auth/data/auth_repository.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/domain/auth_route_state.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_providers.g.dart';

/// Provides the active [AuthRepository] backed by Supabase when configured, or
/// [UnconfiguredAuthRepository] otherwise.
@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  final config = ref.watch(appConfigProvider);
  if (client == null) {
    return const UnconfiguredAuthRepository();
  }
  return SupabaseAuthRepository(client: client, config: config);
}

/// Live stream of the signed-in [AuthUser], or `null` when signed out.
@Riverpod(keepAlive: true)
Stream<AuthUser?> authUserStream(Ref ref) {
  return ref.watch(authRepositoryProvider).watchAuthUser();
}

/// Synchronizes PowerSync's local SQLite database lifecycle with auth changes:
/// opens & connects after sign-in, and calls `disconnectAndClear()` on
/// sign-out or user switch.
@Riverpod(keepAlive: true)
void authDatabaseLifecycle(Ref ref) {
  ref.listen<AsyncValue<AuthUser?>>(authUserStreamProvider, (previous, next) {
    next.whenData((user) {
      final dbNotifier = ref.read(activePowerSyncDatabaseProvider.notifier);
      if (user == null) {
        unawaited(dbNotifier.disconnectAndClear());
      } else {
        unawaited(dbNotifier.openForUser(user.id));
      }
    });
  }, fireImmediately: true);
}

/// Watches the active user's `profiles` row from local SQLite.
@riverpod
Stream<ProfileModel?> currentProfile(Ref ref) {
  final user = ref.watch(authUserStreamProvider).asData?.value;
  if (user == null) {
    return Stream<ProfileModel?>.value(null);
  }
  return ref.watch(profileRepositoryProvider).watchProfile(user.id);
}

/// Combined auth + onboarding route state consumed by `go_router`.
@riverpod
AuthRouteState authRouteState(Ref ref) {
  ref.watch(authDatabaseLifecycleProvider);

  final authAsync = ref.watch(authUserStreamProvider);
  if (authAsync.isLoading && !authAsync.hasValue) {
    return const AuthRouteState.loading();
  }

  final user = authAsync.asData?.value;
  if (user == null) {
    return const AuthRouteState.signedOut();
  }

  final db = ref.watch(activePowerSyncDatabaseProvider);
  if (db == null) {
    return const AuthRouteState.loading();
  }

  final profileAsync = ref.watch(currentProfileProvider);
  // `isLoading` alone, not `!hasValue`: while the profile stream restarts on
  // the newly opened database it still carries the `null` it read before the
  // database was open. Treating that as "onboarding not done" bounced a
  // returning user /home -> /onboarding -> /home on cold start, mounting the
  // tab shell twice (duplicate GlobalKey, blank Home).
  if (profileAsync.isLoading) {
    return const AuthRouteState.loading();
  }

  final profile = profileAsync.asData?.value;
  return AuthRouteState.signedIn(
    user: user,
    onboardingDone: profile?.onboardingDone ?? false,
  );
}

/// UI state for in-flight sign-in / sign-out / account deletion actions.
@immutable
class AuthActionState {
  const AuthActionState({
    this.activeProvider,
    this.isSigningOut = false,
    this.isDeletingAccount = false,
    this.errorMessage,
  });

  final AuthSignInProvider? activeProvider;
  final bool isSigningOut;
  final bool isDeletingAccount;
  final String? errorMessage;

  bool get isBusy =>
      activeProvider != null || isSigningOut || isDeletingAccount;

  AuthActionState copyWith({
    AuthSignInProvider? activeProvider,
    bool clearActiveProvider = false,
    bool? isSigningOut,
    bool? isDeletingAccount,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthActionState(
      activeProvider: clearActiveProvider
          ? null
          : (activeProvider ?? this.activeProvider),
      isSigningOut: isSigningOut ?? this.isSigningOut,
      isDeletingAccount: isDeletingAccount ?? this.isDeletingAccount,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AuthActionState &&
        other.activeProvider == activeProvider &&
        other.isSigningOut == isSigningOut &&
        other.isDeletingAccount == isDeletingAccount &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(
    activeProvider,
    isSigningOut,
    isDeletingAccount,
    errorMessage,
  );
}

/// Coordinates Google/Apple sign-in, calm error/cancel handling, and sign-out
/// with local PowerSync database clearing.
@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  @override
  AuthActionState build() => const AuthActionState();

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<AuthResult> signInWithGoogle() {
    return _runSignIn(
      AuthSignInProvider.google,
      () => ref.read(authRepositoryProvider).signInWithGoogle(),
    );
  }

  Future<AuthResult> signInWithApple() {
    return _runSignIn(
      AuthSignInProvider.apple,
      () => ref.read(authRepositoryProvider).signInWithApple(),
    );
  }

  Future<AuthResult> signInWithEmailForDev({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(clearError: true);
    final result = await ref
        .read(authRepositoryProvider)
        .signInWithEmailForDev(email: email, password: password);
    await _handleSignInResult(result);
    return result;
  }

  Future<void> signOut() async {
    if (state.isSigningOut || state.isDeletingAccount) return;
    state = state.copyWith(isSigningOut: true, clearError: true);
    try {
      await _performLocalCleanup(signOutBackend: true);
    } finally {
      if (ref.mounted) {
        state = const AuthActionState();
      }
    }
  }

  /// Permanently deletes the current user on Supabase (cascade removes all
  /// rows), then performs the same local cleanup as [signOut] (cancel
  /// notifications, disconnect & clear PowerSync SQLite, clear auth session).
  ///
  /// Returns `null` on success, or a calm user-facing error message if the
  /// server deletion failed (leaving local data intact).
  Future<String?> deleteAccount() async {
    if (state.isDeletingAccount || state.isSigningOut) return null;
    state = state.copyWith(isDeletingAccount: true, clearError: true);
    try {
      await ref.read(authRepositoryProvider).deleteAccount();
    } on DeleteAccountException catch (error) {
      if (ref.mounted) {
        state = AuthActionState(errorMessage: error.message);
      }
      return error.message;
    } on Object {
      const fallback =
          'Could not delete your account right now. Check your connection and '
          'try again.';
      if (ref.mounted) {
        state = const AuthActionState(errorMessage: fallback);
      }
      return fallback;
    }

    try {
      await _performLocalCleanup(
        signOutBackend: true,
        ignoreSignOutError: true,
      );
    } finally {
      if (ref.mounted) {
        state = const AuthActionState();
      }
    }
    return null;
  }

  Future<void> _performLocalCleanup({
    required bool signOutBackend,
    bool ignoreSignOutError = false,
  }) async {
    final scheduler = ref.read(notificationSchedulerServiceProvider);
    final dbNotifier = ref.read(activePowerSyncDatabaseProvider.notifier);
    final authRepo = ref.read(authRepositoryProvider);
    final themeNotifier = ref.read(themeModeControllerProvider.notifier);

    try {
      await scheduler.cancelOwnedNotifications();
    } on Object {
      // Never block sign-out/delete if local notification cleanup fails.
    }
    await dbNotifier.disconnectAndClear();
    if (signOutBackend) {
      try {
        await authRepo.signOut();
      } on Object {
        if (!ignoreSignOutError) rethrow;
      }
    }
    themeNotifier.resetToSystem();
  }

  Future<AuthResult> _runSignIn(
    AuthSignInProvider provider,
    Future<AuthResult> Function() action,
  ) async {
    if (state.isBusy) {
      return const AuthCancelled();
    }

    state = AuthActionState(activeProvider: provider);
    final result = await action();
    await _handleSignInResult(result);
    return result;
  }

  Future<void> _handleSignInResult(AuthResult result) async {
    switch (result) {
      case AuthSuccess(:final user):
        await ref
            .read(activePowerSyncDatabaseProvider.notifier)
            .openForUser(user.id);
        state = const AuthActionState();
      case AuthCancelled():
        // Cancelled sign-in returns quietly to the Auth screen without error.
        state = const AuthActionState();
      case AuthRedirectInitiated():
        state = const AuthActionState();
      case AuthFailure(:final message):
        state = AuthActionState(errorMessage: message);
    }
  }
}
