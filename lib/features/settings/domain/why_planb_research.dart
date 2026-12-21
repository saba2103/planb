import 'package:meta/meta.dart';

/// One idea on the About › "Why PlanB works" page (R7, D09).
@immutable
class WhyPlanBIdea {
  const WhyPlanBIdea({
    required this.id,
    required this.title,
    required this.body,
    required this.source,
  });

  final String id;
  final String title;
  final String body;
  final String source;
}

// PRODUCT-QUESTION: the R7 frame only links "Why PlanB works"; this copy is
// ours, written from well-replicated findings only (no Grade D
// claims). Confirm wording and grades against the planning project's notes.
const List<WhyPlanBIdea> whyPlanBIdeas = <WhyPlanBIdea>[
  WhyPlanBIdea(
    id: 'planning_fallacy',
    title: 'Start from the 24 hours you have',
    body:
        'People tend to underestimate how long things take, even tasks they '
        'have done many times. Seeing the whole day, with your Fixed time '
        'already in it, keeps your plan honest about what fits.',
    source:
        'Buehler, Griffin & Ross, 1994 · Journal of Personality and Social '
        'Psychology',
  ),
  WhyPlanBIdea(
    id: 'implementation_intentions',
    title: 'Decide when, not just what',
    body:
        'Plans that say when and where you will do something are followed '
        'through more often than goals alone. Giving a task a time on your '
        'day turns "I should" into "at 6 PM, I will".',
    source:
        'Gollwitzer & Sheeran, 2006 · Advances in Experimental Social '
        'Psychology',
  ),
  WhyPlanBIdea(
    id: 'fresh_start',
    title: 'Use fresh starts',
    body:
        'The start of a week or a month feels like a clean slate, and people '
        'are more likely to act on their goals then. PlanB offers a short '
        'planning moment at those points, and you can turn it off.',
    source: 'Dai, Milkman & Riis, 2014 · Management Science',
  ),
  WhyPlanBIdea(
    id: 'offloading',
    title: 'Get it out of your head',
    body:
        'Writing an intention down frees up memory and makes it more likely '
        'you act on it later, as long as you come back to it. Task Dump is '
        'that place, and PlanB reminds you when dump tasks are waiting.',
    source: 'Risko & Gilbert, 2016 · Trends in Cognitive Sciences',
  ),
  WhyPlanBIdea(
    id: 'progress',
    title: 'See your progress',
    body:
        'Keeping track of progress makes people more likely to reach their '
        'goals, especially when it is recorded and visible. Charts show what '
        'your days actually held, without streaks or guilt.',
    source: 'Harkin et al., 2016 · Psychological Bulletin',
  ),
];
