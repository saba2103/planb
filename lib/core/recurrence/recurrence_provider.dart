import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/recurrence/rrule_recurrence_engine.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'recurrence_provider.g.dart';

/// Provides PlanB's [RecurrenceEngine] implementation.
@Riverpod(keepAlive: true)
RecurrenceEngine recurrenceEngine(Ref ref) => const RruleRecurrenceEngine();
