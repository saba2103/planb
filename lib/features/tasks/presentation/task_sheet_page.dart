import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Responsive modal [Page] for `/task/new` and `/task/:id/edit`.
///
/// - Phone (`< 600 px`): modal bottom sheet with drag handle & rounded top.
/// - Tablet (`600..1024 px`): centered dialog (`maxWidth: 520`).
/// - Desktop (`> 1024 px`): right-aligned side panel (`width: 480`).
class PlanBTaskSheetPage<T> extends Page<T> {
  const PlanBTaskSheetPage({
    required this.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) {
    return _PlanBTaskSheetRoute<T>(settings: this, child: child);
  }
}

class _PlanBTaskSheetRoute<T> extends PageRoute<T> {
  _PlanBTaskSheetRoute({required this.child, super.settings});

  final Widget child;

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => true;

  @override
  Color get barrierColor => const Color(0x73000000);

  @override
  String get barrierLabel => 'Dismiss task sheet';

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 220);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return PlanBResponsiveTaskContainer(child: child);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    if (width > 1024) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    }

    if (width >= 600) {
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: child,
        ),
      );
    }

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    );
  }
}

/// Hosts a task sheet as a bottom sheet on phones, a dialog on tablets, or a
/// right-side panel on desktop viewports.
class PlanBResponsiveTaskContainer extends StatelessWidget {
  const PlanBResponsiveTaskContainer({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final height = media.size.height;
    final keyboardInset = media.viewInsets.bottom;

    if (width > 1024) {
      return Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: Material(
            color: colors.surfaceDefault,
            elevation: 12,
            child: Container(
              width: 480,
              height: double.infinity,
              decoration: BoxDecoration(
                color: colors.surfaceDefault,
                border: Border(left: BorderSide(color: colors.borderDefault)),
              ),
              child: child,
            ),
          ),
        ),
      );
    }

    if (width >= 600) {
      return Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            PlanBPrimitives.spacing6,
            PlanBPrimitives.spacing6,
            PlanBPrimitives.spacing6,
            PlanBPrimitives.spacing6 + keyboardInset,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: (height - keyboardInset) * 0.9,
            ),
            child: Material(
              color: colors.surfaceDefault,
              elevation: 16,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border11),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
          ),
        ),
      );
    }

    // Phone bottom sheet
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboardInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: (height - keyboardInset) * 0.94,
          ),
          child: Material(
            color: colors.surfaceDefault,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(PlanBPrimitives.border12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    top: PlanBPrimitives.spacing3,
                    bottom: PlanBPrimitives.spacing1,
                  ),
                  child: Center(
                    child: Container(
                      width: PlanBPrimitives.size14,
                      height: PlanBPrimitives.spacing1,
                      decoration: BoxDecoration(
                        color: colors.borderDisabled,
                        borderRadius: BorderRadius.circular(
                          PlanBPrimitives.border100,
                        ),
                      ),
                    ),
                  ),
                ),
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Presents a nested picker or confirmation sheet adaptively: modal bottom
/// sheet on phones (`< 600 px`) and centered dialog on tablet/desktop.
Future<T?> showPlanBAdaptiveSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final colors = context.planBColors;
  if (width >= 600) {
    return showDialog<T>(
      context: context,
      barrierColor: const Color(0x73000000),
      builder: (dialogContext) => Dialog(
        backgroundColor: colors.surfaceDefault,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBPrimitives.border11),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440, maxHeight: 680),
          child: builder(dialogContext),
        ),
      ),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: colors.surfaceDefault,
    barrierColor: const Color(0x73000000),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(PlanBPrimitives.border12),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    builder: builder,
  );
}
