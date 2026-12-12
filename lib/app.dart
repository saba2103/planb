import 'package:material_ui/material_ui.dart';

/// Root widget for PlanB.
///
/// Theme, navigation, backend, and auth are intentionally out of scope for P00.
class PlanBApp extends StatelessWidget {
  const PlanBApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'PlanB', home: PlaceholderHomeScreen());
  }
}

/// Minimal P00 placeholder showing the app name in bundled Montserrat.
class PlaceholderHomeScreen extends StatelessWidget {
  const PlaceholderHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'PlanB',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 32,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
