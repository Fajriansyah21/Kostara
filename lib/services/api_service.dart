import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_config.dart';

typedef JsonMap = Map<String, dynamic>;
typedef StringMap = Map<String, String>;

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final JsonMap? payload;

  const ApiException(this.statusCode, this.message, {this.payload});

  @override
  String toString() => message;
}

class ApiService {
  static const String _tokenKey = 'auth_token';

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<StringMap> _headers({bool withAuth = true}) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (withAuth) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<StringMap> _multipartHeaders({bool withAuth = true}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (withAuth) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  JsonMap _parseResponse(http.Response response) {
    final code = response.statusCode;
    if (code >= 200 && code < 300) {
      if (response.body.isEmpty) return {};
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : {};
    }

    var message = 'Terjadi kesalahan pada server (HTTP $code).';
    JsonMap? payload;
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
          message = decoded['message']?.toString() ?? message;
          final errors = decoded['errors'];
          if (errors is Map && errors.values.isNotEmpty) {
            final first = errors.values.first;
            if (first is List && first.isNotEmpty) {
              message = first.first.toString();
            }
          }
        }
      } catch (_) {}
    }
    throw ApiException(code, message, payload: payload);
  }

  Future<JsonMap> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(ApiConfig.timeout);
      return _parseResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        0,
        'Waktu koneksi habis. Pastikan server Laravel aktif.',
      );
    } on http.ClientException {
      throw const ApiException(
        0,
        'Tidak dapat terhubung ke server. Periksa alamat API, CORS, atau jaringan.',
      );
    } catch (_) {
      throw const ApiException(
        0,
        'Terjadi gangguan koneksi ke server. Coba lagi.',
      );
    }
  }

  Future<JsonMap> get(
    String endpoint, {
    StringMap? query,
    bool auth = true,
  }) async {
    final headers = await _headers(withAuth: auth);
    var uri = Uri.parse('${ApiConfig.apiBaseUrl}$endpoint');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }
    return _send(() => http.get(uri, headers: headers));
  }

  Future<JsonMap> post(
    String endpoint,
    JsonMap body, {
    bool auth = true,
  }) async {
    final headers = await _headers(withAuth: auth);
    return _send(
      () => http.post(
        Uri.parse('${ApiConfig.apiBaseUrl}$endpoint'),
        headers: headers,
        body: jsonEncode(body),
      ),
    );
  }

  Future<JsonMap> put(
    String endpoint,
    JsonMap body, {
    bool auth = true,
  }) async {
    final headers = await _headers(withAuth: auth);
    return _send(
      () => http.put(
        Uri.parse('${ApiConfig.apiBaseUrl}$endpoint'),
        headers: headers,
        body: jsonEncode(body),
      ),
    );
  }

  Future<JsonMap> delete(String endpoint, {bool auth = true}) async {
    final headers = await _headers(withAuth: auth);
    return _send(
      () => http.delete(
        Uri.parse('${ApiConfig.apiBaseUrl}$endpoint'),
        headers: headers,
      ),
    );
  }

  Future<JsonMap> postMultipart(
    String endpoint, {
    Map<String, String>? fields,
    String? fileFieldName,
    Uint8List? fileBytes,
    String? fileName,
    bool auth = true,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.apiBaseUrl}$endpoint'),
      )..headers.addAll(await _multipartHeaders(withAuth: auth));
      if (fields != null) request.fields.addAll(fields);
      if (fileFieldName != null && fileBytes != null && fileName != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            fileFieldName,
            fileBytes,
            filename: fileName,
          ),
        );
      }
      final streamed = await request.send().timeout(ApiConfig.uploadTimeout);
      final response = await http.Response.fromStream(streamed)
          .timeout(ApiConfig.uploadTimeout);
      return _parseResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        0,
        'Waktu unggah habis. Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        0,
        'Tidak dapat mengunggah foto. Periksa alamat API, CORS, atau jaringan.',
      );
    } catch (_) {
      throw const ApiException(
        0,
        'Terjadi gangguan saat mengunggah foto. Coba lagi.',
      );
    }
  }

  Future<Uint8List> getPrivateBytes(String urlOrPath) async {
    try {
      final token = await getToken();
      final headers = <String, String>{
        'Accept': '*/*',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final uri = Uri.parse(urlOrPath);
      final Uri requestUri;
      if (uri.hasScheme) {
        requestUri = uri;
      } else if (urlOrPath.startsWith('/api/')) {
        final base = Uri.parse(ApiConfig.apiBaseUrl);
        requestUri = Uri.parse('${base.origin}$urlOrPath');
      } else if (urlOrPath.startsWith('/')) {
        requestUri = Uri.parse('${ApiConfig.apiBaseUrl}$urlOrPath');
      } else {
        requestUri = Uri.parse('${ApiConfig.apiBaseUrl}/$urlOrPath');
      }

      final response = await http.get(requestUri, headers: headers)
          .timeout(ApiConfig.timeout);
      if (response.statusCode == 200) return response.bodyBytes;
      throw ApiException(
        response.statusCode,
        _errorMessageFromResponse(response),
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        0,
        'Waktu koneksi habis. Pastikan server Laravel aktif.',
      );
    } on http.ClientException {
      throw const ApiException(
        0,
        'Tidak dapat terhubung ke server. Periksa alamat API, CORS, atau jaringan.',
      );
    } catch (_) {
      throw const ApiException(
        0,
        'Terjadi gangguan koneksi ke server. Coba lagi.',
      );
    }
  }

  Future<JsonMap> postMultipartBytes(
    String endpoint, {
    Map<String, String> fields = const {},
    required String fileField,
    required Uint8List bytes,
    required String filename,
  }) async {
    final token = await getToken();
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.apiBaseUrl}$endpoint'),
    )
      ..headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.fields.addAll(fields);
    request.files.add(
      http.MultipartFile.fromBytes(fileField, bytes, filename: filename),
    );

    try {
      final streamed = await request.send().timeout(ApiConfig.uploadTimeout);
      final response = await http.Response.fromStream(streamed)
          .timeout(ApiConfig.uploadTimeout);
      return _parseResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        0,
        'Waktu unggah habis. Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        0,
        'Tidak dapat mengunggah berkas. Periksa alamat API, CORS, atau jaringan.',
      );
    } catch (_) {
      throw const ApiException(
        0,
        'Terjadi gangguan saat mengunggah berkas. Coba lagi.',
      );
    }
  }

  String _errorMessageFromResponse(http.Response response) {
    final code = response.statusCode;
    var message = 'Terjadi kesalahan pada server (HTTP $code).';
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          message = decoded['message']?.toString() ?? message;
        }
      } catch (_) {}
    }
    return message;
  }
}
