// ignore_for_file: file_names

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'Verifikasi_Otp.dart';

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
      debugShowCheckedModeBanner: false,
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
      home:
          home ??
          LoginPage(authRepository: authRepository, sessionStore: sessionStore),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.authRepository, this.sessionStore});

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

  void _showTenantInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Future<void> _requestOtp() async {
    if (!_formKey.currentState!.validate()) return;
    final phone = _emailController.text.trim();
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final isPhone =
        RegExp(r'^[+0-9\s().-]+$').hasMatch(phone) &&
        digits.length >= 8 &&
        digits.length <= 15;
    if (!isPhone) {
      setState(
        () => _error =
            'Masukkan nomor WhatsApp yang valid untuk menggunakan OTP.',
      );
      return;
    }
    final repository = widget.authRepository;
    if (repository == null) {
      setState(() => _error = 'Koneksi API belum dikonfigurasi.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final otpRequest = await repository.requestOtp(
        noHp: _emailController.text.trim(),
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VerifikasiOtpPage(
            phone: otpRequest.phone,
            otpRequest: otpRequest,
            authRepository: repository,
            sessionStore: widget.sessionStore,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Tidak dapat mengirim kode OTP.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
      setState(() {
        _error = error.statusCode == 401 ? 'Sandi salah!' : error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Tidak dapat terhubung ke server.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = (MediaQuery.sizeOf(context).width * 0.055).clamp(
      16.0,
      32.0,
    );
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned(top: -90, right: -70, child: _Arc(size: 210)),
            const Positioned(top: -50, right: -30, child: _Arc(size: 145)),
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                24,
                horizontalPadding,
                28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: SizedBox(
                    key: const ValueKey('login-content'),
                    width: double.infinity,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: kostaraNavy,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Text(
                                  'K',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 20,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 11),
                              const Text(
                                'KOSTARA',
                                style: TextStyle(
                                  color: kostaraNavy,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const Spacer(),
                              const Text(
                                'PENYEWA',
                                style: TextStyle(
                                  color: kostaraMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.4,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 38),
                          const Text(
                            'Selamat datang,\nPenyewa Kostara',
                            style: TextStyle(
                              color: kostaraNavy,
                              fontSize: 30,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Masuk untuk melihat informasi hunian dan mengelola kebutuhan kos Anda.',
                            style: TextStyle(
                              color: Color(0xFF687583),
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: kostaraCard,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: kostaraLine),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x120D2438),
                                  blurRadius: 22,
                                  offset: Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Masuk ke akun Anda',
                                  style: TextStyle(
                                    color: kostaraNavy,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const Text(
                                  'Gunakan email atau nomor WhatsApp terdaftar.',
                                  style: TextStyle(
                                    color: kostaraMuted,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 23),
                                const Text(
                                  'Email atau Nomor WhatsApp',
                                  style: TextStyle(
                                    color: kostaraNavy,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autocorrect: false,
                                  decoration: const InputDecoration(
                                    hintText: 'nama@email.com atau 08xx',
                                    prefixIcon: Icon(
                                      Icons.alternate_email_rounded,
                                      size: 20,
                                    ),
                                  ),
                                  validator: (value) {
                                    final contact = value?.trim() ?? '';
                                    final isEmail = RegExp(
                                      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                    ).hasMatch(contact);
                                    final digits = contact.replaceAll(
                                      RegExp(r'[^0-9]'),
                                      '',
                                    );
                                    final isPhone =
                                        RegExp(r'^[+0-9\s().-]+$')
                                            .hasMatch(contact) &&
                                        digits.length >= 8 &&
                                        digits.length <= 15;
                                    if (!isEmail && !isPhone) {
                                      return 'Masukkan email atau nomor WhatsApp yang valid.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 22),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Kata Sandi',
                                        style: TextStyle(
                                          color: kostaraNavy,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      key: const ValueKey('forgot-password'),
                                      onPressed: () => _showTenantInfo(
                                        'Lupa kata sandi?',
                                        'Hubungi pengelola kos untuk membantu memulihkan akses akun Anda.',
                                      ),
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        minimumSize: const Size(44, 44),
                                        tapTargetSize:
                                            MaterialTapTargetSize.padded,
                                      ),
                                      child: const Text('Lupa sandi?'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                TextFormField(
                                  key: const ValueKey('password-field'),
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    hintText: 'Masukkan kata sandi',
                                    prefixIcon: const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 20,
                                    ),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword
                                          ? 'Tampilkan kata sandi'
                                          : 'Sembunyikan kata sandi',
                                      onPressed: () => setState(
                                        () => _obscurePassword =
                                            !_obscurePassword,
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
                                      return 'Kata sandi wajib diisi.';
                                    }
                                    return null;
                                  },
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 14),
                                  Text(
                                    _error!,
                                    style: const TextStyle(
                                      color: kostaraError,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 22),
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
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text('Masuk'),
                                            SizedBox(width: 8),
                                            Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _loading ? null : _requestOtp,
                                  icon: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _loading
                                        ? 'Mengirim kode OTP...'
                                        : 'Masuk dengan OTP WhatsApp',
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: kostaraNavy,
                                    minimumSize: const Size.fromHeight(52),
                                    side: const BorderSide(color: kostaraLine),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    textStyle: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                  'Belum punya akun? ',
                                  style: TextStyle(
                                    color: Color(0xFF687583),
                                    fontSize: 14,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _showTenantInfo(
                                    'Daftar sebagai penyewa',
                                    'Untuk membuat akun penyewa, hubungi pengelola kos dan minta tautan atau undangan pendaftaran Kostara.',
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    minimumSize: const Size(44, 44),
                                  ),
                                  child: const Text('Daftar'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Center(
                            child: Text(
                              'Dengan melanjutkan, Anda menyetujui Ketentuan Layanan Kostara.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: kostaraMuted,
                                fontSize: 11,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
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

class OtpRequest {
  const OtpRequest({
    required this.phone,
    required this.expiredInSeconds,
    this.otpDebug,
  });

  final String phone;
  final int expiredInSeconds;
  final String? otpDebug;

  factory OtpRequest.fromJson(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is! Map) throw const ApiException('Respons OTP tidak valid.');
    final json = Map<String, dynamic>.from(data);
    if (json['no_hp'] is! String) {
      throw const ApiException('Respons OTP tidak valid.');
    }
    return OtpRequest(
      phone: json['no_hp'] as String,
      expiredInSeconds: json['expired_in_seconds'] is int
          ? json['expired_in_seconds'] as int
          : 300,
      otpDebug: json['otp_debug'] as String?,
    );
  }
}

abstract class AuthRepository {
  Future<AuthSession> login({required String email, required String password});

  Future<OtpRequest> requestOtp({required String noHp});

  Future<AuthSession> verifyOtp({required String noHp, required String code});

  Future<AuthUser> profile(String token);

  Future<void> logout(String token);
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({String? baseUrl, http.Client? client})
    : baseUrl = (baseUrl ?? defaultApiBaseUrl).replaceFirst(RegExp(r'/$'), ''),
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
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'email': email.trim(), 'password': password}),
    );
    return AuthSession.fromLogin(_decodeResponse(response));
  }

  @override
  Future<OtpRequest> requestOtp({required String noHp}) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/auth/otp/request'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'no_hp': noHp.trim()}),
    );
    return OtpRequest.fromJson(_decodeResponse(response));
  }

  @override
  Future<AuthSession> verifyOtp({
    required String noHp,
    required String code,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/auth/otp/verify'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'no_hp': noHp.trim(), 'kode_otp': code}),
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
    return {'Accept': 'application/json', 'Authorization': 'Bearer $token'};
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
