@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/features/auth/data/auth_repository.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/auth/presentation/auth_screen.dart';

const _viewports = <String, Size>{
  '390': Size(390, 850),
  '834': Size(834, 1194),
  '1440': Size(1440, 1024),
};

void main() {
  for (final themeMode in const [ThemeMode.light, ThemeMode.dark]) {
    final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';
    for (final entry in _viewports.entries) {
      final widthLabel = entry.key;
      final size = entry.value;

      testWidgets('golden auth ($themeName, ${widthLabel}w)', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                const UnconfiguredAuthRepository(),
              ),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildPlanBThemeData(Brightness.light),
              darkTheme: buildPlanBThemeData(Brightness.dark),
              themeMode: themeMode,
              home: const AuthScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('p03/auth_${themeName}_${widthLabel}w.png'),
        );
      });
    }
  }
}
