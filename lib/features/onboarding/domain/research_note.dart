import 'package:meta/meta.dart';

/// How strong the evidence behind a [ResearchNote] is.
enum ResearchStrength {
  strong('Research: strong'),
  moderate('Research: moderate');

  ResearchStrength(this.label);

  final String label;
}

/// Short "Why this works" explainer shown in a bottom sheet during onboarding.
@immutable
class ResearchNote {
  const ResearchNote({
    required this.id,
    required this.title,
    required this.strength,
    required this.body,
    required this.source,
  });

  final String id;
  final String title;
  final ResearchStrength strength;
  final String body;
  final String source;

  /// Plan backwards (24h) step.
  // PRODUCT-QUESTION: body and source for the 24h step's sheet are not in
  // Figma (only the offloading sheet is); copy written from the planning
  // fallacy research named in the P14a prompt.
  static const ResearchNote planningFallacy = ResearchNote(
    id: 'planning_fallacy',
    title: 'Why this works',
    strength: ResearchStrength.strong,
    body:
        'People tend to underestimate how long tasks take, even ones they have '
        'done before. Seeing every hour of the day, with your fixed time '
        'already in it, keeps estimates realistic.',
    source:
        'Source: Buehler, Griffin & Ross, 1994 · Journal of '
        'Personality and Social Psychology',
  );

  /// The "two places" step (copy from Figma `2198:78703`).
  static const ResearchNote offloading = ResearchNote(
    id: 'offloading',
    title: 'Why this works',
    strength: ResearchStrength.strong,
    body:
        'Writing an intention down outside your head frees up memory and makes '
        'you more likely to act on it later. The catch: you have to come back '
        'to it, so PlanB reminds you when dump tasks are waiting.',
    source: 'Source: Risko & Gilbert, 2016 · Trends in Cognitive Sciences',
  );

  /// Head start step ("Why we show this").
  // PRODUCT-QUESTION: the head start frame links "Why we show this ›" but has
  // no sheet copy; this endowed-progress line (Grade B) is ours.
  static const ResearchNote headStart = ResearchNote(
    id: 'head_start',
    title: 'Why we show this',
    strength: ResearchStrength.moderate,
    body:
        'People keep going more readily when they can see progress already '
        'made. Your routine is time already planned, so the rest of your '
        'plan starts from what is left.',
    source:
        'Source: Nunes & Drèze, 2006 · Journal of Consumer '
        'Research',
  );
}
