import 'package:material_ui/material_ui.dart';

import '../models/auth_models.dart';
import '../screens/login_screen.dart';
import '../services/api_auth_repository.dart';
import '../services/auth_repository.dart';
import 'app_theme.dart';

class KostaraPenyewaApp extends StatelessWidget {
  const KostaraPenyewaApp({
    super.key,
    this.authRepository,
    this.sessionStore,
    this.home,
  });

  final AuthRepository? authRepository;
  final SessionStore? sessionStore;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    final repository = authRepository ?? ApiAuthRepository();
    final store = sessionStore ?? SecureSessionStore();
    return MaterialApp(
      title: 'Kostara Penyewa',
      debugShowCheckedModeBanner: false,
      theme: buildKostaraTheme(),
      home: home ?? LoginPage(authRepository: repository, sessionStore: store),
    );
  }
}
