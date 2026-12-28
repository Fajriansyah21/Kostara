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

  const ApiException(this.statusCode, this.message);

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
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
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
    throw ApiException(code, message);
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
}
