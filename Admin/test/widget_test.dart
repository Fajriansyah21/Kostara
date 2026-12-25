import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Menampilkan halaman login saat belum ada sesi admin', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const KostaraAdminApp());
    await tester.pumpAndSettle();

    expect(find.text('Kostara Admin'), findsOneWidget);
    expect(find.text('MASUK'), findsOneWidget);
  });
}
