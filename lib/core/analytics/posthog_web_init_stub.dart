/// Non-web stub — native Android/iOS SDKs initialize directly through
/// `Posthog().setup(config)`.
Future<void> ensurePostHogWebInitialized({
  required String apiKey,
  required String host,
}) async {}
