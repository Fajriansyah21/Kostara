import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String originUrl = kIsWeb
      ? 'http://localhost:8000'
      : 'http://10.0.2.2:8000';

  static const String apiBaseUrl = '$originUrl/api';
  static const Duration timeout = Duration(seconds: 15);
}
