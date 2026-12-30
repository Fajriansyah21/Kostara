String? validateContact(String? value) {
  final contact = value?.trim() ?? '';
  final isEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(contact);
  final digits = contact.replaceAll(RegExp(r'[^0-9]'), '');
  final isPhone =
      RegExp(r'^[+0-9\s().-]+$').hasMatch(contact) &&
      digits.length >= 8 &&
      digits.length <= 15;

  if (!isEmail && !isPhone) {
    return 'Masukkan email atau nomor WhatsApp yang valid.';
  }
  return null;
}

String? validateWhatsApp(String? value) {
  final phone = value?.trim() ?? '';
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  final isPhone =
      RegExp(r'^[+0-9\s().-]+$').hasMatch(phone) &&
      digits.length >= 8 &&
      digits.length <= 15;

  if (!isPhone) {
    return 'Masukkan nomor WhatsApp yang valid untuk menggunakan OTP.';
  }
  return null;
}

String? validatePassword(String? value) {
  if ((value ?? '').isEmpty) return 'Kata sandi wajib diisi.';
  return null;
}

String displayPhone(String phone) {
  final local = phone.startsWith('62') ? '0${phone.substring(2)}' : phone;
  if (local.length < 8) return local;
  return local.replaceFirstMapped(
    RegExp(r'^(\d{4})(\d{4})(\d+)$'),
    (match) => '${match[1]} ${match[2]} ${match[3]}',
  );
}
