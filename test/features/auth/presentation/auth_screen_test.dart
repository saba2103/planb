import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/auth/data/auth_repository.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/auth/presentation/auth_screen.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    this.googleResult = const AuthCancelled(),
    this.appleResult = const AuthCancelled(),
  });

  AuthResult googleResult;
  AuthResult appleResult;
  int googleCalls = 0;
  int appleCalls = 0;
  int signOutCalls = 0;
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  AuthUser? _current;

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> watchAuthUser() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<AuthResult> signInWithGoogle() async {
    googleCalls += 1;
    return googleResult;
  }

  @override
  Future<AuthResult> signInWithApple() async {
    appleCalls += 1;
    return appleResult;
  }

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
    _current = null;
    _controller.add(null);
  }

  @override
  Future<void> deleteAccount() async {
    _current = null;
    _controller.add(null);
  }

  @override
  Future<AuthResult> signInWithEmailForDev({
    required String email,
    required String password,
    bool createIfMissing = true,
  }) async {
    return const AuthCancelled();
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  group('AuthScreen', () {
    testWidgets(
      'displays 3-slide carousel, Apple + Google buttons (>= 44px), and '
      'Terms/Privacy links',
      (tester) async {
        final fakeRepo = _FakeAuthRepository();
        addTearDown(fakeRepo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              home: const AuthScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Slide 1
        expect(find.text('Plan B'), findsOneWidget);
        expect(
          find.text('Plan Backwards,\nBeginning with the end in mind'),
          findsOneWidget,
        );

        // Tap dot 2 -> Slide 2
        await tester.tap(find.bySemanticsLabel('Slide 2 of 3'));
        await tester.pumpAndSettle();
        expect(
          find.text('Built for Unpredictable Days,\nNot Perfect Schedules'),
          findsOneWidget,
        );

        // Tap dot 3 -> Slide 3
        await tester.tap(find.bySemanticsLabel('Slide 3 of 3'));
        await tester.pumpAndSettle();
        expect(
          find.text('A System That Thinks the Way\nHumans Actually Do'),
          findsOneWidget,
        );

        // Both Apple & Google CTAs shown with >= 44px tap targets
        final appleBtn = find.byKey(const Key('auth_apple_button'));
        final googleBtn = find.byKey(const Key('auth_google_button'));
        expect(appleBtn, findsOneWidget);
        expect(googleBtn, findsOneWidget);
        expect(
          tester.getSize(appleBtn).height,
          greaterThanOrEqualTo(PlanBMetrics.layoutMinTapTarget),
        );
        expect(
          tester.getSize(googleBtn).height,
          greaterThanOrEqualTo(PlanBMetrics.layoutMinTapTarget),
        );
        expect(find.text('Continue with Apple'), findsOneWidget);
        expect(find.text('Continue with Google'), findsOneWidget);
      },
    );

    testWidgets(
      'cancelled sign-in returns quietly without any error banner or dialog',
      (tester) async {
        final fakeRepo = _FakeAuthRepository();
        addTearDown(fakeRepo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              home: const AuthScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('auth_google_button')));
        await tester.pumpAndSettle();
        expect(fakeRepo.googleCalls, 1);
        expect(find.byKey(const Key('auth_error_banner')), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);

        await tester.tap(find.byKey(const Key('auth_apple_button')));
        await tester.pumpAndSettle();
        expect(fakeRepo.appleCalls, 1);
        expect(find.byKey(const Key('auth_error_banner')), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
      },
    );

    testWidgets('failed sign-in shows a calm dismissible inline error banner', (
      tester,
    ) async {
      final fakeRepo = _FakeAuthRepository(
        googleResult: const AuthFailure(
          'We could not reach the server. Check your connection and try again.',
        ),
        appleResult: const AuthFailure(
          'Sign in with Apple could not be completed. Please try again.',
        ),
      );
      addTearDown(fakeRepo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
          child: MaterialApp(
            theme: buildPlanBThemeData(Brightness.light),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('auth_google_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('auth_error_banner')), findsOneWidget);
      expect(
        find.text(
          'We could not reach the server. Check your connection and try again.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('auth_error_dismiss_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('auth_error_banner')), findsNothing);

      await tester.tap(find.byKey(const Key('auth_apple_button')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Sign in with Apple could not be completed. Please try again.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders cleanly at 200% text scale in dark mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeRepo = _FakeAuthRepository();
      addTearDown(fakeRepo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 850),
              textScaler: TextScaler.linear(2),
            ),
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              darkTheme: buildPlanBThemeData(Brightness.dark),
              themeMode: ThemeMode.dark,
              home: const AuthScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
