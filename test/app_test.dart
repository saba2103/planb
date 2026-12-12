import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';

void main() {
  group('PlanBApp', () {
    testWidgets('renders PlanB placeholder in Montserrat', (tester) async {
      await tester.pumpWidget(const ProviderScope(child: PlanBApp()));

      final titleFinder = find.text('PlanB');
      expect(titleFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(titleFinder);
      expect(textWidget.style?.fontFamily, 'Montserrat');
    });

    testWidgets('renders without overflow in dark mode at 200% text scale', (
      tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 850),
            textScaler: TextScaler.linear(2),
          ),
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: const PlaceholderHomeScreen(),
          ),
        ),
      );

      expect(find.text('PlanB'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
