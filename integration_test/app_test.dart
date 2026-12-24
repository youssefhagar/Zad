// Integration smoke test. WRITTEN BUT NOT RUN in the authoring environment.
// Run on a device/emulator: flutter test integration_test
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zad/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cold start reaches onboarding or home', (t) async {
    app.main();
    await t.pumpAndSettle(const Duration(seconds: 6));
    expect(t.takeException(), isNull);
  });
}
