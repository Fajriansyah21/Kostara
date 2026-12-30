// ignore_for_file: file_names

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

const String defaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

const Color kostaraCream = Color(0xFFF6F2EA);
const Color kostaraNavy = Color(0xFF243447);
const Color kostaraMuted = Color(0xFF9AA0A6);
const Color kostaraLine = Color(0xFFE6E1D6);
const Color kostaraCard = Colors.white;
const Color kostaraError = Color(0xFFB42318);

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
    return MaterialApp(
      title: 'Kostara Penyewa',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: kostaraCream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kostaraNavy,
          primary: kostaraNavy,
          surface: kostaraCard,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFFF8F6F1),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: kostaraLine),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: kostaraLine),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: kostaraNavy, width: 1.4),
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kostaraNavy,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      home: home ??
          LoginPage(
            authRepository: authRepository,
            sessionStore: sessionStore,
          ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    this.authRepository,
    this.sessionStore,
  });

  final AuthRepository? authRepository;
  final SessionStore? sessionStore;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final repository = widget.authRepository;
    if (repository == null) {
      setState(() => _error = 'Koneksi API belum dikonfigurasi.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final session = await repository.login(
        email: _emailController.text,
        password: _passwordController.text,
      );
      await widget.sessionStore?.save(session);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => HomePage(
            session: session,
            authRepository: repository,
            sessionStore: widget.sessionStore,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Tidak dapat terhubung ke server.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned(top: -90, right: -70, child: _Arc(size: 210)),
            const Positioned(top: -50, right: -30, child: _Arc(size: 145)),
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: kostaraNavy,
                            shape: BoxShape.circle,
                          ),
                          child: const Text(
                            'K',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        const Text(
                          'KOSTARA',
                          style: TextStyle(
                            color: kostaraNavy,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const Spacer(),
                        const Text(
                          'PENGHUNI',
                          style: TextStyle(
                            color: kostaraMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 42),
                    const Text(
                      'HUNIAN\nTENANG.',
                      style: TextStyle(
                        color: kostaraNavy,
                        fontSize: 40,
                        height: 0.95,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Wrap(
                      spacing: 8,
                      children: [
                        _InfoChip('MASUK'),
                        _InfoChip('AKUN PENGHUNI'),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: kostaraCard,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x12000000),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Masuk ke hunianmu',
                            style: TextStyle(
                              color: kostaraNavy,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                            ),
                            validator: (value) {
                              final email = value?.trim() ?? '';
                              if (email.isEmpty || !email.contains('@')) {
                                return 'Masukkan email yang valid.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Tampilkan password'
                                    : 'Sembunyikan password',
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if ((value ?? '').isEmpty) {
                                return 'Password wajib diisi.';
                              }
                              return null;
                            },
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              style: const TextStyle(color: kostaraError),
                            ),
                          ],
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Masuk'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Center(
                      child: Text(
                        'Dengan masuk, kamu menyetujui ketentuan Kostara.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: kostaraMuted, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: kostaraLine),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: kostaraNavy,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _Arc extends StatelessWidget {
  const _Arc({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: kostaraLine, width: 18),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.session,
    required this.authRepository,
    this.sessionStore,
  });

  final AuthSession session;
  final AuthRepository authRepository;
  final SessionStore? sessionStore;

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
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Profil tidak dapat dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    try {
      await widget.authRepository.logout(_session.token);
    } catch (_) {
      // Local session is still cleared when the API cannot be reached.
    }
    await widget.sessionStore?.clear();
    if (!mounted) return;
    await Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => LoginPage(
          authRepository: widget.authRepository,
          sessionStore: widget.sessionStore,
        ),
      ),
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

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.role,
    this.email,
    this.phone,
  });

  final int id;
  final String name;
  final String role;
  final String? email;
  final String? phone;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as int,
      name: (json['nama_lengkap'] as String?)?.trim().isNotEmpty == true
          ? (json['nama_lengkap'] as String).trim()
          : 'Penghuni',
      role: (json['role'] as String?) ?? 'penyewa',
      email: json['email'] as String?,
      phone: json['no_hp'] as String?,
    );
  }
}

class AuthSession {
  const AuthSession({
    required this.token,
    required this.tokenType,
    required this.user,
  });

  final String token;
  final String tokenType;
  final AuthUser user;

  AuthSession copyWith({AuthUser? user}) {
    return AuthSession(
      token: token,
      tokenType: tokenType,
      user: user ?? this.user,
    );
  }

  factory AuthSession.fromLogin(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is! Map) {
      throw const ApiException('Respons login tidak valid.');
    }
    final json = Map<String, dynamic>.from(data);
    final user = json['user'];
    if (json['token'] is! String || user is! Map) {
      throw const ApiException('Respons login tidak valid.');
    }
    return AuthSession(
      token: json['token'] as String,
      tokenType: (json['token_type'] as String?) ?? 'Bearer',
      user: AuthUser.fromJson(Map<String, dynamic>.from(user)),
    );
  }
}

abstract class SessionStore {
  Future<void> save(AuthSession session);
  Future<void> clear();
}

class MemorySessionStore implements SessionStore {
  AuthSession? session;

  @override
  Future<void> save(AuthSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'kostara_access_token';
  static const _tokenTypeKey = 'kostara_token_type';
  final FlutterSecureStorage _storage;

  @override
  Future<void> save(AuthSession session) async {
    await _storage.write(key: _tokenKey, value: session.token);
    await _storage.write(key: _tokenTypeKey, value: session.tokenType);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _tokenTypeKey);
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

abstract class AuthRepository {
  Future<AuthSession> login({
    required String email,
    required String password,
  });

  Future<AuthUser> profile(String token);

  Future<void> logout(String token);
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = (baseUrl ?? defaultApiBaseUrl).replaceFirst(RegExp(r'/$'), ''),
        _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: const {'Accept': 'application/json', 'Content-Type': 'application/json'},
      body: jsonEncode({'email': email.trim(), 'password': password}),
    );
    return AuthSession.fromLogin(_decodeResponse(response));
  }

  @override
  Future<AuthUser> profile(String token) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/api/profil'),
      headers: _authHeaders(token),
    );
    final body = _decodeResponse(response);
    final data = body['data'];
    if (data is! Map || data['user'] is! Map) {
      throw const ApiException('Respons profil tidak valid.');
    }
    return AuthUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  @override
  Future<void> logout(String token) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/auth/logout'),
      headers: _authHeaders(token),
    );
    _decodeResponse(response);
  }

  Map<String, String> _authHeaders(String token) {
    return {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      body = decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
    } catch (_) {
      body = <String, dynamic>{};
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        (body['message'] as String?) ?? 'Permintaan ke server gagal.',
        statusCode: response.statusCode,
      );
    }
    return body;
  }
}