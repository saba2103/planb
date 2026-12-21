import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/onboarding/domain/research_note.dart';

/// Small brand link (`"Why this works ›"`) that opens [WhyThisWorksSheet].
class WhyThisWorksLink extends StatelessWidget {
  const WhyThisWorksLink({
    required this.note,
    this.label = 'Why this works',
    super.key,
  });

  final ResearchNote note;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          key: Key('why_this_works_link_${note.id}'),
          onTap: () => showWhyThisWorksSheet(context, note),
          borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: Text(
                '$label  ›',
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textBrand,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the short research explainer for [note] as a bottom sheet.
Future<void> showWhyThisWorksSheet(BuildContext context, ResearchNote note) {
  final colors = context.planBColors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: colors.surfaceDefault,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(PlanBPrimitives.border12),
      ),
    ),
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(PlanBPrimitives.spacing5),
        child: WhyThisWorksSheet(note: note),
      ),
    ),
  );
}

/// Research explainer card matching Figma `2198:78703`.
class WhyThisWorksSheet extends StatelessWidget {
  const WhyThisWorksSheet({required this.note, super.key});

  final ResearchNote note;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      key: Key('why_this_works_sheet_${note.id}'),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing4,
        vertical: PlanBPrimitives.spacing3,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            runSpacing: PlanBPrimitives.spacing2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                note.title,
                style: PlanBTypography.bodyBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing2,
                  vertical: PlanBPrimitives.spacing1,
                ),
                decoration: BoxDecoration(
                  color: colors.colorsSuccessLight,
                  borderRadius: BorderRadius.circular(
                    PlanBPrimitives.border100,
                  ),
                ),
                child: Text(
                  note.strength.label,
                  style: PlanBTypography.captionsSmMedium.copyWith(
                    color: colors.colorsSuccess,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            note.body,
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            note.source,
            key: const Key('why_this_works_source'),
            style: PlanBTypography.captionsSmMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
