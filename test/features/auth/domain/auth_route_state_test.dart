import 'package:flutter_test/flutter_test.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/domain/auth_route_state.dart';

void main() {
  const user = AuthUser(
    id: 'user-1',
    email: 'saba@planb.app',
    displayName: 'Saba',
  );

  group('computeAuthRedirect', () {
    test('does not redirect while auth state is loading', () {
      expect(
        computeAuthRedirect(
          location: '/home',
          authState: const AuthRouteState.loading(),
        ),
        isNull,
      );
    });

    test('redirects signed-out user to /auth', () {
      expect(
        computeAuthRedirect(
          location: '/home',
          authState: const AuthRouteState.signedOut(),
        ),
        '/auth',
      );
      expect(
        computeAuthRedirect(
          location: '/auth',
          authState: const AuthRouteState.signedOut(),
        ),
        isNull,
      );
    });

    test(
      'redirects signed-in user with onboarding_done=false to /onboarding',
      () {
        const state = AuthRouteState.signedIn(
          user: user,
          onboardingDone: false,
        );
        expect(
          computeAuthRedirect(location: '/home', authState: state),
          '/onboarding',
        );
        expect(
          computeAuthRedirect(location: '/auth', authState: state),
          '/onboarding',
        );
        expect(
          computeAuthRedirect(location: '/onboarding', authState: state),
          isNull,
        );
      },
    );

    test('redirects signed-in user with onboarding_done=true to /home', () {
      const state = AuthRouteState.signedIn(user: user, onboardingDone: true);
      expect(computeAuthRedirect(location: '/auth', authState: state), '/home');
      expect(
        computeAuthRedirect(location: '/onboarding', authState: state),
        '/home',
      );
      expect(computeAuthRedirect(location: '/', authState: state), '/home');
      expect(computeAuthRedirect(location: '/home', authState: state), isNull);
      expect(
        computeAuthRedirect(location: '/calendar', authState: state),
        isNull,
      );
      expect(computeAuthRedirect(location: '/todo', authState: state), isNull);
    });

    test('allows /dev/* routes only when allowDevRoutes is true', () {
      expect(
        computeAuthRedirect(
          location: '/dev/sync',
          authState: const AuthRouteState.signedOut(),
          allowDevRoutes: true,
        ),
        isNull,
      );
      expect(
        computeAuthRedirect(
          location: '/dev/sync',
          authState: const AuthRouteState.signedOut(),
        ),
        '/auth',
      );
    });
  });
}
