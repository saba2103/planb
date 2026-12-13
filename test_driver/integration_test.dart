import 'package:integration_test/integration_test_driver.dart';

/// Standard Flutter integration_test driver used for Chrome (`flutter drive`)
/// in CI (`--target=integration_test/app_flows_test.dart`).
Future<void> main() => integrationDriver();
