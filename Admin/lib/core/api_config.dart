import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _configuredOrigin = String.fromEnvironment(
    'KOSTARA_API_ORIGIN',
  );

  static const String originUrl = _configuredOrigin != ''
      ? _configuredOrigin
      : kIsWeb
      ? 'http://localhost:8000'
      : 'http://10.0.2.2:8000';

  static const String apiBaseUrl = '$originUrl/api';
  static const Duration timeout = Duration(seconds: 15);
  static const Duration uploadTimeout = Duration(seconds: 30);

  static String resolveUrl(String path) {
    final value = path.trim();
    if (value.isEmpty) return originUrl;
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) return value;
    return '$originUrl/${value.replaceFirst(RegExp(r'^/+'), '')}';
  }
}
