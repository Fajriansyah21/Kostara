class ApiConfig {
  // Emulator Android mengakses localhost laptop lewat 10.0.2.2
  // Ganti ke IP Wi-Fi laptop jika uji di HP fisik
  static const String originUrl = 'http://10.0.2.2:8000';
  static const String apiBaseUrl = '$originUrl/api';
  static const Duration timeout = Duration(seconds: 15);
}
