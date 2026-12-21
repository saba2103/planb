@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/features/notifications/presentation/notification_permission_explainer_dialog.dart';

void main() {
  Future<void> pumpExplainerGolden(
    WidgetTester tester, {
    required Brightness brightness,
    required bool isWeb,
    required String goldenName,
  }) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildPlanBThemeData(Brightness.light),
        darkTheme: buildPlanBThemeData(Brightness.dark),
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        home: Scaffold(
          backgroundColor: brightness == Brightness.dark
              ? const Color(0xFF0D0D0D)
              : const Color(0xFFF2F2F2),
          body: Center(
            child: NotificationPermissionExplainerDialog(isWeb: isWeb),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('p08b/$goldenName.png'),
    );
  }

  testWidgets('notification explainer mobile · light', (tester) async {
    await pumpExplainerGolden(
      tester,
      brightness: Brightness.light,
      isWeb: false,
      goldenName: 'explainer_mobile_light',
    );
  });

  testWidgets('notification explainer mobile · dark', (tester) async {
    await pumpExplainerGolden(
      tester,
      brightness: Brightness.dark,
      isWeb: false,
      goldenName: 'explainer_mobile_dark',
    );
  });

  testWidgets('notification explainer web · light', (tester) async {
    await pumpExplainerGolden(
      tester,
      brightness: Brightness.light,
      isWeb: true,
      goldenName: 'explainer_web_light',
    );
  });

  testWidgets('notification explainer web · dark', (tester) async {
    await pumpExplainerGolden(
      tester,
      brightness: Brightness.dark,
      isWeb: true,
      goldenName: 'explainer_web_dark',
    );
  });
}
