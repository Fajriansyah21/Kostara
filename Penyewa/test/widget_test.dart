import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_penyewa/Aplikasi/Login.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('app starts on the tenant login screen', (tester) async {
    await tester.pumpWidget(const KostaraPenyewaApp());

    expect(find.text('KOSTARA'), findsOneWidget);
    expect(find.text('HUNIAN\nTENANG.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
  });
}
