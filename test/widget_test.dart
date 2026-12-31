import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Pengujian memastikan aplikasi tidak crash saat konfigurasi Supabase kosong dan menampilkan AuthScreen
  testWidgets(
    'Menampilkan AuthScreen tanpa crash saat konfigurasi Supabase kosong',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const KostaraAdminApp());
      await tester.pumpAndSettle();

      // Verifikasi elemen utama layar autentikasi multi-role muncul
      expect(find.text('KOSTARA'), findsOneWidget);
      expect(find.text('Masuk'), findsWidgets);
      expect(find.text('Daftar'), findsOneWidget);
    },
  );
}
