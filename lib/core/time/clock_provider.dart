import 'package:planb/core/time/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clock_provider.g.dart';

/// Provides the injectable [Clock] used across domain logic and repositories.
@Riverpod(keepAlive: true)
Clock clock(Ref ref) => const SystemClock();
