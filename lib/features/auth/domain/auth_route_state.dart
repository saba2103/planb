import 'package:meta/meta.dart';
import 'package:planb/features/auth/domain/auth_models.dart';

/// High-level authentication lifecycle status for routing decisions.
enum AuthStatus { loading, signedOut, signedIn }

/// Combined auth + onboarding snapshot used by `go_router` redirect logic.
@immutable
class AuthRouteState {
  const AuthRouteState({
    required this.status,
    this.user,
    this.onboardingDone = false,
    this.isDatabaseReady = false,
  });

  const AuthRouteState.loading() : this(status: AuthStatus.loading);

  const AuthRouteState.signedOut() : this(status: AuthStatus.signedOut);

  const AuthRouteState.signedIn({
    required AuthUser user,
    required bool onboardingDone,
    bool isDatabaseReady = true,
  }) : this(
         status: AuthStatus.signedIn,
         user: user,
         onboardingDone: onboardingDone,
         isDatabaseReady: isDatabaseReady,
       );

  final AuthStatus status;
  final AuthUser? user;
  final bool onboardingDone;
  final bool isDatabaseReady;

  @override
  bool operator ==(Object other) {
    return other is AuthRouteState &&
        other.status == status &&
        other.user == user &&
        other.onboardingDone == onboardingDone &&
        other.isDatabaseReady == isDatabaseReady;
  }

  @override
  int get hashCode =>
      Object.hash(status, user, onboardingDone, isDatabaseReady);
}

/// Pure routing decision function tested independently of Flutter widgets:
///
/// - Debug routes (`/dev/gallery`, `/dev/sync`) are allowed through when
///   [allowDevRoutes] is true.
/// - While [AuthStatus.loading], no redirect occurs.
/// - Signed out -> `/auth`.
/// - Signed in with `profiles.onboarding_done == false` -> `/onboarding`.
/// - Signed in with `profiles.onboarding_done == true` -> `/home` if currently
///   on `/auth`, `/onboarding`, or `/`.
String? computeAuthRedirect({
  required String location,
  required AuthRouteState authState,
  bool allowDevRoutes = false,
}) {
  if (allowDevRoutes && location.startsWith('/dev/')) {
    return null;
  }

  switch (authState.status) {
    case AuthStatus.loading:
      return null;
    case AuthStatus.signedOut:
      return location == '/auth' ? null : '/auth';
    case AuthStatus.signedIn:
      if (!authState.onboardingDone) {
        return location == '/onboarding' ? null : '/onboarding';
      }
      if (location == '/auth' || location == '/onboarding' || location == '/') {
        return '/home';
      }
      return null;
  }
}
