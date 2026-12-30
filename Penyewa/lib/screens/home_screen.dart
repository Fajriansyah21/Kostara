import 'package:material_ui/material_ui.dart';

import '../core/app_config.dart';
import '../models/auth_models.dart';
import '../services/auth_repository.dart';

typedef LoginPageBuilder = Widget Function(BuildContext context);

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.session,
    required this.authRepository,
    this.sessionStore,
    this.loginBuilder,
  });

  final AuthSession session;
  final AuthRepository authRepository;
  final SessionStore? sessionStore;
  final LoginPageBuilder? loginBuilder;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late AuthSession _session = widget.session;
  bool _loading = true;
  bool _loggingOut = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await widget.authRepository.profile(_session.token);
      if (!mounted) return;
      setState(() {
        _session = _session.copyWith(user: profile);
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Profil tidak dapat dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    try {
      await widget.authRepository.logout(_session.token);
    } catch (_) {
      // Session lokal tetap dihapus jika server tidak dapat dijangkau.
    }
    await widget.sessionStore?.clear();
    if (!mounted) return;
    final loginBuilder = widget.loginBuilder;
    if (loginBuilder == null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    await Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: loginBuilder),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _session.user;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kostaraCream,
        foregroundColor: kostaraNavy,
        elevation: 0,
        title: const Text('Kostara'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Halo, ${user.name}',
              style: const TextStyle(
                color: kostaraNavy,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(user.email ?? user.phone ?? 'Akun penghuni'),
            if (_loading) ...[
              const SizedBox(height: 24),
              const CircularProgressIndicator(color: kostaraNavy),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: kostaraError)),
            ],
            const Spacer(),
            FilledButton(
              onPressed: _loggingOut ? null : _logout,
              child: Text(_loggingOut ? 'Keluar...' : 'Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
