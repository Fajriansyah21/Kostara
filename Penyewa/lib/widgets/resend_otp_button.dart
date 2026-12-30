import 'package:material_ui/material_ui.dart';

import '../core/app_config.dart';

class ResendOtpButton extends StatelessWidget {
  const ResendOtpButton({
    super.key,
    required this.remainingSeconds,
    required this.sending,
    required this.onResend,
  });

  final int remainingSeconds;
  final bool sending;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    if (remainingSeconds > 0) {
      return Text(
        'Kirim ulang kode dalam ${remainingSeconds}s',
        style: const TextStyle(color: kostaraMuted, fontSize: 13),
      );
    }
    return TextButton.icon(
      onPressed: sending ? null : onResend,
      icon: sending
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.refresh_rounded, size: 18),
      label: const Text('Kirim Ulang OTP'),
    );
  }
}
