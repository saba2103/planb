import 'dart:async';

import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/onboarding/presentation/onboarding_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_time_zone_repair.g.dart';

/// Gives a profile stuck on the `UTC` default the device's time zone, once per
/// signed-in user per app run.
///
/// PlanB has no time zone setting, so a stored `UTC` only ever means "not
/// detected". Any other valid zone is kept, even if the device is elsewhere.
// PRODUCT-QUESTION: should the profile's zone follow the device when the user
// travels? For now it stays on the zone detected first.
@Riverpod(keepAlive: true)
void profileTimeZoneRepair(Ref ref) {
  String? handledUserId;

  Future<void> repair(ProfileModel profile) async {
    try {
      final deviceZone = await ref
          .read(deviceTimeZoneResolverProvider)
          .resolveTimeZone();
      if (!ref.mounted || deviceZone == DayPolicy.defaultTimeZone) return;
      await ref
          .read(profileRepositoryProvider)
          .replaceUnsetTimeZone(
            userId: profile.userId,
            storedTimeZone: profile.timeZone,
            timeZone: deviceZone,
          );
    } on Object {
      // Try again on the next profile update.
      handledUserId = null;
    }
  }

  ref.listen(currentProfileProvider, (_, next) {
    final profile = next.asData?.value;
    if (profile == null || profile.userId == handledUserId) return;
    final storedZone = DayPolicy.normalizeTimeZone(profile.timeZone);
    if (storedZone != DayPolicy.defaultTimeZone) return;
    handledUserId = profile.userId;
    unawaited(repair(profile));
  }, fireImmediately: true);
}
