import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:planb/core/monitoring/sentry_bootstrap.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Mobile custom URL scheme used for OAuth callbacks (e.g. Apple Sign-In on
/// Android). Matches `AndroidManifest.xml` and `ios/Runner/Info.plist`.
const planBMobileOAuthRedirectUrl = 'club.planbapp.saba://login-callback/';

/// Calm user-facing exception thrown when account deletion fails.
class DeleteAccountException implements Exception {
  const DeleteAccountException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository contract for PlanB authentication.
abstract interface class AuthRepository {
  AuthUser? get currentUser;

  Stream<AuthUser?> watchAuthUser();

  Future<AuthResult> signInWithGoogle();

  Future<AuthResult> signInWithApple();

  Future<void> signOut();

  /// Permanently deletes the signed-in auth user on the backend (which
  /// cascades and removes all user rows in Supabase).
  Future<void> deleteAccount();

  /// Debug-only helper for testing against local `supabase start` before
  /// staging Google/Apple OAuth credentials are provisioned.
  Future<AuthResult> signInWithEmailForDev({
    required String email,
    required String password,
    bool createIfMissing = true,
  });
}

/// SHA-256 hex digest of [rawNonce], the form Google and Apple expect.
/// The raw value goes to Supabase, which hashes it and compares the two.
String hashNonce(String rawNonce) =>
    sha256.convert(utf8.encode(rawNonce)).toString();

/// Maps a Supabase [sb.User] into PlanB's pure-Dart [AuthUser].
AuthUser mapSupabaseUser(sb.User user) {
  final meta = user.userMetadata ?? const <String, dynamic>{};
  final rawName = (meta['full_name'] ?? meta['name']) as String?;
  final rawAvatar = (meta['avatar_url'] ?? meta['picture']) as String?;
  final rawProvider =
      user.appMetadata['provider'] as String? ??
      (user.identities?.isNotEmpty ?? false
          ? user.identities!.first.provider
          : null);
  return AuthUser(
    id: user.id,
    email: user.email,
    displayName: rawName?.trim().isEmpty ?? true ? null : rawName!.trim(),
    avatarUrl: rawAvatar?.trim().isEmpty ?? true ? null : rawAvatar!.trim(),
    provider: rawProvider?.trim().isEmpty ?? true ? null : rawProvider!.trim(),
  );
}

/// Translates auth/network exceptions into calm, user-facing PlanB copy.
String calmAuthErrorMessage(Object error) {
  if (error is sb.AuthException) {
    final msg = error.message.toLowerCase();
    if (msg.contains('cancel')) {
      return 'Sign-in was cancelled.';
    }
    if (msg.contains('network') ||
        msg.contains('socket') ||
        msg.contains('failed host lookup') ||
        msg.contains('connection')) {
      return 'We could not reach the server. Check your connection and try '
          'again.';
    }
    if (msg.contains('provider is not enabled')) {
      return 'This sign-in provider is not enabled on the current backend yet.';
    }
    return error.message;
  }

  final text = error.toString().toLowerCase();
  if (text.contains('socketexception') ||
      text.contains('clientexception') ||
      text.contains('failed host lookup') ||
      text.contains('network')) {
    return 'We could not reach the server. Check your connection and try '
        'again.';
  }
  return 'Something went wrong while signing in. Please try again.';
}

/// Production [AuthRepository] backed by Supabase Auth, native `google_sign_in`
/// (Android/iOS), native `sign_in_with_apple` (iOS), and Supabase OAuth
/// redirects (web Google/Apple and Android Apple).
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({required this.client, required this.config});

  final sb.SupabaseClient client;
  final AppConfig config;
  bool _googleInitialized = false;

  /// Raw nonce for native Google sign-in. Google receives its SHA-256 hash
  /// (set once, when the Google SDK is initialised) and puts that hash in
  /// the ID token; Supabase receives the raw value and checks it matches.
  String? _googleRawNonce;

  @override
  AuthUser? get currentUser {
    final user = client.auth.currentUser;
    return user == null ? null : mapSupabaseUser(user);
  }

  @override
  Stream<AuthUser?> watchAuthUser() async* {
    yield currentUser;
    yield* client.auth.onAuthStateChange.map((event) {
      final user = event.session?.user;
      return user == null ? null : mapSupabaseUser(user);
    });
  }

  bool get _isNativeMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get _isNativeApplePlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<AuthResult> signInWithGoogle() async {
    try {
      if (_isNativeMobile) {
        return await _signInWithGoogleNative();
      }
      final launched = await client.auth.signInWithOAuth(
        sb.OAuthProvider.google,
        redirectTo: kIsWeb ? Uri.base.origin : planBMobileOAuthRedirectUrl,
      );
      if (!launched) {
        return const AuthFailure(
          'Could not open Google sign-in. Please try again.',
        );
      }
      return const AuthRedirectInitiated();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return const AuthCancelled();
      }
      await reportError(
        error,
        StackTrace.current,
        context: 'auth_google_native',
      );
      return const AuthFailure(
        'Google sign-in could not be completed. Please try again.',
      );
    } on Exception catch (error, stackTrace) {
      await reportError(error, stackTrace, context: 'auth_google');
      return AuthFailure(calmAuthErrorMessage(error));
    }
  }

  Future<AuthResult> _signInWithGoogleNative() async {
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    if (!config.hasGoogleWebClientId ||
        (isIos && !config.hasGoogleIosClientId)) {
      return const AuthFailure(
        'Google sign-in keys are not configured in this build yet.',
      );
    }

    if (!_googleInitialized) {
      final rawNonce = client.auth.generateRawNonce();
      await GoogleSignIn.instance.initialize(
        clientId: isIos ? config.googleIosClientId : null,
        serverClientId: config.googleWebClientId,
        nonce: hashNonce(rawNonce),
      );
      _googleRawNonce = rawNonce;
      _googleInitialized = true;
    }

    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      return const AuthFailure(
        'Google did not return an ID token. Please try again.',
      );
    }

    final authorization =
        await account.authorizationClient.authorizationForScopes(const <String>[
          'email',
          'profile',
        ]) ??
        await account.authorizationClient.authorizeScopes(const <String>[
          'email',
          'profile',
        ]);

    final response = await client.auth.signInWithIdToken(
      provider: sb.OAuthProvider.google,
      idToken: idToken,
      accessToken: authorization.accessToken,
      nonce: _googleRawNonce,
    );

    final user = response.user;
    if (user == null) {
      return const AuthFailure('Could not finish signing in with Google.');
    }
    return AuthSuccess(mapSupabaseUser(user));
  }

  @override
  Future<AuthResult> signInWithApple() async {
    try {
      if (_isNativeApplePlatform) {
        return await _signInWithAppleNative();
      }
      final launched = await client.auth.signInWithOAuth(
        sb.OAuthProvider.apple,
        redirectTo: kIsWeb ? Uri.base.origin : planBMobileOAuthRedirectUrl,
      );
      if (!launched) {
        return const AuthFailure(
          'Could not open Apple sign-in. Please try again.',
        );
      }
      return const AuthRedirectInitiated();
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        return const AuthCancelled();
      }
      await reportError(error, StackTrace.current, context: 'auth_apple');
      return const AuthFailure(
        'Sign in with Apple could not be completed. Please try again.',
      );
    } on Exception catch (error, stackTrace) {
      await reportError(error, stackTrace, context: 'auth_apple');
      return AuthFailure(calmAuthErrorMessage(error));
    }
  }

  Future<AuthResult> _signInWithAppleNative() async {
    final rawNonce = client.auth.generateRawNonce();
    final hashedNonce = hashNonce(rawNonce);

    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: <AppleIDAuthorizationScopes>[
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: hashedNonce,
    );

    final idToken = credential.identityToken;
    if (idToken == null || idToken.isEmpty) {
      return const AuthFailure(
        'Apple did not return an identity token. Please try again.',
      );
    }

    final response = await client.auth.signInWithIdToken(
      provider: sb.OAuthProvider.apple,
      idToken: idToken,
      nonce: rawNonce,
    );

    // Apple only shares the user's full name on the first sign-in.
    final fullName = [
      credential.givenName?.trim(),
      credential.familyName?.trim(),
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    if (fullName.isNotEmpty) {
      try {
        await client.auth.updateUser(
          sb.UserAttributes(data: <String, dynamic>{'full_name': fullName}),
        );
      } on Exception {
        // Non-fatal: profile display name can also be filled in Onboarding.
      }
    }

    final user = response.user;
    if (user == null) {
      return const AuthFailure('Could not finish signing in with Apple.');
    }
    return AuthSuccess(mapSupabaseUser(user));
  }

  @override
  Future<void> signOut() async {
    if (_googleInitialized && _isNativeMobile) {
      try {
        await GoogleSignIn.instance.signOut();
      } on Exception {
        // Best-effort native Google sign-out.
      }
    }
    await client.auth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    try {
      final response = await client.functions.invoke(
        'delete-account',
        body: const <String, dynamic>{'confirm': 'DELETE'},
      );
      if (response.status >= 200 && response.status < 300) {
        return;
      }
      throw const DeleteAccountException(
        'Could not delete your account right now. Please try again.',
      );
    } on sb.FunctionException catch (error, stackTrace) {
      if (error.status == 404) {
        // Fallback to the SECURITY DEFINER RPC when running against local
        // Supabase without `supabase functions serve`.
        try {
          await client.rpc<void>(
            'delete_my_account',
            params: const <String, dynamic>{'confirmation': 'DELETE'},
          );
          return;
        } on Exception catch (rpcError, rpcStack) {
          await reportError(rpcError, rpcStack, context: 'delete_account_rpc');
          throw DeleteAccountException(calmAuthErrorMessage(rpcError));
        }
      }
      await reportError(error, stackTrace, context: 'delete_account_fn');
      throw const DeleteAccountException(
        'Could not delete your account right now. Check your connection and '
        'try again.',
      );
    } on DeleteAccountException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      await reportError(error, stackTrace, context: 'delete_account');
      throw DeleteAccountException(calmAuthErrorMessage(error));
    }
  }

  @override
  Future<AuthResult> signInWithEmailForDev({
    required String email,
    required String password,
    bool createIfMissing = true,
  }) async {
    if (!kDebugMode) {
      return const AuthFailure('Developer sign-in is only available in debug.');
    }
    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user != null) {
        return AuthSuccess(mapSupabaseUser(user));
      }
    } on sb.AuthException catch (error) {
      if (!createIfMissing) {
        return AuthFailure(calmAuthErrorMessage(error));
      }
      try {
        final signUp = await client.auth.signUp(
          email: email.trim(),
          password: password,
        );
        final user = signUp.user;
        if (user != null) {
          return AuthSuccess(mapSupabaseUser(user));
        }
      } on Exception catch (signUpError) {
        return AuthFailure(calmAuthErrorMessage(signUpError));
      }
    } on Exception catch (error) {
      return AuthFailure(calmAuthErrorMessage(error));
    }
    return const AuthFailure('Could not sign in with local credentials.');
  }
}

/// Safe fallback [AuthRepository] used when Supabase is not initialized (e.g.
/// local builds launched without `--dart-define-from-file=env/staging.json`).
class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> watchAuthUser() => Stream<AuthUser?>.value(null);

  @override
  Future<AuthResult> signInWithGoogle() async {
    return const AuthFailure(
      'Backend keys are not configured yet. Launch with env/staging.json.',
    );
  }

  @override
  Future<AuthResult> signInWithApple() async {
    return const AuthFailure(
      'Backend keys are not configured yet. Launch with env/staging.json.',
    );
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() async {
    throw const DeleteAccountException(
      'Backend keys are not configured yet. Launch with env/staging.json.',
    );
  }

  @override
  Future<AuthResult> signInWithEmailForDev({
    required String email,
    required String password,
    bool createIfMissing = true,
  }) async {
    return const AuthFailure(
      'Local Supabase is not configured. Launch with env/staging.json.',
    );
  }
}
