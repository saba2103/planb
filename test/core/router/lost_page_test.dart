import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/auth/domain/auth_route_state.dart';
import 'package:planb/features/home/presentation/home_providers.dart';

void main() {
  /// Opens [location] and returns how often the lost page was asked for, and
  /// the path the app ended on.
  Future<(int, String)> open(
    WidgetTester tester,
    String location, {
    bool hasLostPage = true,
    AuthRouteState? auth,
  }) async {
    var shown = 0;
    final router = createAppRouter(
      initialLocation: location,
      redirect: auth == null
          ? null
          : (_, state) =>
                computeAuthRedirect(location: state.uri.path, authState: auth),
      showLostPage: () {
        shown++;
        return hasLostPage;
      },
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(
            FixedClock(DateTime.utc(2026, 12, 15, 7, 12, 49)),
          ),
          homeLiveTickerEnabledProvider.overrideWithValue(false),
        ],
        child: PlanBApp(routerOverride: router),
      ),
    );
    await tester.pumpAndSettle();
    return (shown, router.routeInformationProvider.value.uri.path);
  }

  testWidgets('an unknown address shows the lost page', (tester) async {
    expect((await open(tester, '/some/missing?x=1')).$1, 1);
  });

  testWidgets('it also shows while sign-in is still loading', (tester) async {
    final result = await open(
      tester,
      '/missing',
      auth: const AuthRouteState.loading(),
    );
    expect(result.$1, 1);
  });

  testWidgets('without a lost page (Android, iOS) it opens Home', (
    tester,
  ) async {
    expect(await open(tester, '/missing', hasLostPage: false), (1, '/home'));
  });

  testWidgets('a sign-in result is not a missing page', (tester) async {
    expect(await open(tester, '/error=access_denied&error_code=x'), (
      0,
      '/home',
    ));
  });

  testWidgets('a known address opens as before', (tester) async {
    expect(await open(tester, '/calendar'), (0, '/calendar'));
  });
}
