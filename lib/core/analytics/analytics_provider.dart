import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analytics_provider.g.dart';

/// Provides the active [PlanBAnalytics] sink.
///
/// Defaults to [NoOpPlanBAnalytics] until P10b wires PostHog.
@Riverpod(keepAlive: true)
PlanBAnalytics planBAnalytics(Ref ref) => const NoOpPlanBAnalytics();
