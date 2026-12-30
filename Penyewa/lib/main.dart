import 'package:material_ui/material_ui.dart';

import 'Aplikasi/Login.dart';

void main() {
  runApp(
    KostaraPenyewaApp(
      authRepository: ApiAuthRepository(),
      sessionStore: SecureSessionStore(),
    ),
  );
}
