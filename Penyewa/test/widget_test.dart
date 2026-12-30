import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_penyewa/Aplikasi/Login.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('app starts without the Flutter debug banner', (tester) async {
    await tester.pumpWidget(const KostaraPenyewaApp());

    expect(find.text('DEBUG'), findsNothing);
    expect(find.text('KOSTARA'), findsOneWidget);
  });

  testWidgets('login form keeps equal horizontal screen margins', (
    tester,
  ) async {
    for (final width in [320.0, 390.0, 768.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const KostaraPenyewaApp());

      final contentRect = tester.getRect(
        find.byKey(const ValueKey('login-content')),
      );
      final leftMargin = contentRect.left;
      final rightMargin = width - contentRect.right;

      expect(leftMargin, greaterThanOrEqualTo(16));
      expect(rightMargin, greaterThanOrEqualTo(16));
      expect((leftMargin - rightMargin).abs(), lessThan(1));
    }
  });
}
