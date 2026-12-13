// ©️2026 AHM
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ahm_raffle/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders the AHM Raffle home screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AhmRaffleApp());
    await tester.pumpAndSettle();

    expect(find.text('AHM Raffle'), findsOneWidget);
    expect(find.text('مدیریت شرکت‌کنندگان'), findsOneWidget);
    expect(find.text('شروع قرعه‌کشی'), findsOneWidget);
  });
}
