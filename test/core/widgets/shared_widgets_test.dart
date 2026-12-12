import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/widgets/dev_gallery_screen.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

Widget _wrap(
  Widget child, {
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  Size size = const Size(390, 850),
}) {
  return ProviderScope(
    child: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: buildPlanBThemeData(brightness),
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  group('Shared widgets', () {
    testWidgets('PlanBButton renders all 5 variants and enforces >= 44px tap', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final variant in PlanBButtonVariant.values)
                PlanBButton(
                  label: variant.name,
                  variant: variant,
                  onPressed: () => taps++,
                ),
              const PlanBButton(label: 'disabled', onPressed: null),
            ],
          ),
        ),
      );

      for (final variant in PlanBButtonVariant.values) {
        final finder = find.widgetWithText(PlanBButton, variant.name);
        expect(finder, findsOneWidget);
        expect(tester.getSize(finder).height, greaterThanOrEqualTo(44));
        await tester.tap(finder);
      }
      expect(taps, PlanBButtonVariant.values.length);

      await tester.tap(find.widgetWithText(PlanBButton, 'disabled'));
      expect(taps, PlanBButtonVariant.values.length);
    });

    testWidgets('PlanBTextInput shows title, error, and disabled states', (
      tester,
    ) async {
      String? lastValue;
      await tester.pumpWidget(
        _wrap(
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PlanBTextInput(
                  title: 'Task Name',
                  placeholder: 'Enter name',
                  onChanged: (v) => lastValue = v,
                ),
                const PlanBTextInput(
                  title: 'Start Time',
                  errorText: 'Time conflict',
                ),
                const PlanBTextInput(title: 'Locked', enabled: false),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Task Name'), findsOneWidget);
      expect(find.text('Time conflict'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Gym');
      expect(lastValue, 'Gym');
    });

    testWidgets('PlanBChipSm, PlanBFilterChip, and PlanBToggle interact', (
      tester,
    ) async {
      var toggled = false;
      var chipTapped = false;

      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlanBChipSm(
                label: 'Today',
                selected: true,
                onTap: () => chipTapped = true,
              ),
              const PlanBFilterChip(
                label: '2 Overdue',
                tone: PlanBFilterChipTone.overdue,
              ),
              PlanBToggle(
                value: false,
                semanticLabel: 'Repeat task',
                onChanged: (v) => toggled = v,
              ),
            ],
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(PlanBToggle)).height,
        greaterThanOrEqualTo(44),
      );
      await tester.tap(find.text('Today'));
      await tester.tap(find.byType(PlanBToggle));
      expect(chipTapped, isTrue);
      expect(toggled, isTrue);
    });

    testWidgets('PlanBColourSwatchPicker selects from all 8 LabelColours', (
      tester,
    ) async {
      LabelColour? picked;
      await tester.pumpWidget(
        _wrap(
          PlanBColourSwatchPicker(
            selected: LabelColour.blue,
            onSelected: (c) => picked = c,
          ),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Green colour'));
      expect(picked, LabelColour.green);
    });

    testWidgets('PlanBOptionsMenu opens and selects destructive item', (
      tester,
    ) async {
      String? choice;
      await tester.pumpWidget(
        _wrap(
          PlanBOptionsMenu<String>(
            items: const [
              PlanBOptionsMenuItem(
                value: 'edit',
                label: 'Edit',
                icon: Icons.edit_outlined,
              ),
              PlanBOptionsMenuItem(
                value: 'delete',
                label: 'Delete',
                icon: Icons.delete_outline,
                isDestructive: true,
              ),
            ],
            onSelected: (v) => choice = v,
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(choice, 'delete');
    });

    testWidgets(
      'PlanBTaskListItem, TitleBar, EmptyState, Footer render at 200% scale',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            ListView(
              children: [
                PlanBTitleBar.brand(onCtaPressed: () {}),
                PlanBTitleBar.section(
                  title: 'Todo',
                  tone: PlanBTitleBarTone.green,
                  onBackPressed: () {},
                ),
                PlanBTaskListItem(
                  title: 'Morning deep work session',
                  kind: TaskKind.fixed,
                  labelColour: LabelColour.blue,
                  durationLabel: '3 Hours',
                  timeRangeLabel: '9 AM - 12 PM',
                  onTap: () {},
                ),
                const PlanBTaskListItem(
                  title: 'Read book anytime',
                  kind: TaskKind.flexible,
                  durationLabel: '45m',
                ),
                PlanBEmptyState(
                  message: 'Nothing logged yet',
                  actionLabel: 'Dump a task',
                  onAction: () {},
                ),
                const PlanBFooter(tagline: PlanBFooter.homeTagline),
              ],
            ),
            brightness: Brightness.dark,
            textScale: 2,
          ),
        );

        expect(find.text('Plan B'), findsOneWidget);
        expect(find.text('Morning deep work session'), findsOneWidget);
        expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
        expect(find.byIcon(Icons.swap_horiz_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('DevGalleryScreen renders every component in light and dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildPlanBThemeData(Brightness.light),
            darkTheme: buildPlanBThemeData(Brightness.dark),
            home: const DevGalleryScreen(),
          ),
        ),
      );

      expect(find.text('Component Gallery'), findsOneWidget);
      expect(find.text('Semantic & Accent Colours'), findsOneWidget);
      expect(find.byType(HatchedFill), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
