import 'package:meta/meta.dart';

/// Pure Dart representation of an authenticated PlanB user.
@immutable
class AuthUser {
  const AuthUser({
    required this.id,
    this.email,
    this.displayName,
    this.avatarUrl,
    this.provider,
  });

  final String id;
  final String? email;
  final String? displayName;
  final String? avatarUrl;

  /// Raw auth provider key (e.g. `'google'`, `'apple'`, `'email'`).
  final String? provider;

  /// Human-readable sign-in provider subtitle for Profile & Settings.
  String get signInProviderLabel {
    final normalized = provider?.trim().toLowerCase();
    return switch (normalized) {
      'google' => 'Signed in with Google',
      'apple' => 'Signed in with Apple',
      'email' => 'Signed in with Email',
      null || '' => 'Signed in',
      _ =>
        'Signed in with '
            '${normalized.substring(0, 1).toUpperCase()}'
            '${normalized.substring(1)}',
    };
  }

  /// First letter suitable for `PlanBAvatar`.
  String get initial {
    final source = (displayName?.trim().isNotEmpty ?? false)
        ? displayName!.trim()
        : (email?.trim().isNotEmpty ?? false)
        ? email!.trim()
        : 'P';
    return source.substring(0, 1).toUpperCase();
  }

  @override
  bool operator ==(Object other) {
    return other is AuthUser &&
        other.id == id &&
        other.email == email &&
        other.displayName == displayName &&
        other.avatarUrl == avatarUrl &&
        other.provider == provider;
  }

  @override
  int get hashCode => Object.hash(id, email, displayName, avatarUrl, provider);
}

/// Sign-in provider options supported by PlanB.
enum AuthSignInProvider { google, apple }

/// Outcome of a sign-in attempt.
sealed class AuthResult {
  const AuthResult();
}

/// Native sign-in succeeded and established a Supabase session.
final class AuthSuccess extends AuthResult {
  const AuthSuccess(this.user);

  final AuthUser user;
}

/// The user dismissed or cancelled the sign-in flow.
///
/// Must return quietly to the auth screen without an error banner or dialog.
final class AuthCancelled extends AuthResult {
  const AuthCancelled();
}

/// An OAuth redirect flow (web or Android Apple Sign-In) was launched;
/// completion will arrive through the auth state stream / deep link callback.
final class AuthRedirectInitiated extends AuthResult {
  const AuthRedirectInitiated();
}

/// Sign-in failed with a calm, user-facing message.
final class AuthFailure extends AuthResult {
  const AuthFailure(this.message);

  final String message;
}
