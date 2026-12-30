import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_config.dart';

class OtpDigitInput extends StatelessWidget {
  const OtpDigitInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.error,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool error;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final digits = controller.text;
    return Semantics(
      label: 'Masukkan 6 digit kode OTP',
      textField: true,
      child: Stack(
        children: [
          Positioned.fill(
            child: TextField(
              key: const ValueKey('otp-input'),
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(otpLength),
              ],
              showCursor: false,
              style: const TextStyle(color: Colors.transparent, fontSize: 1),
              decoration: const InputDecoration(
                border: InputBorder.none,
                counterText: '',
              ),
              onSubmitted: (_) => onSubmitted(),
            ),
          ),
          IgnorePointer(
            child: Row(
              children: List.generate(otpLength, (index) {
                final hasDigit = index < digits.length;
                final isActive = index == digits.length;
                final isFocusedCell = isActive && focusNode.hasFocus;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index == otpLength - 1 ? 0 : 8,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: kostaraCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: error
                              ? kostaraError
                              : isFocusedCell
                              ? kostaraNavy
                              : kostaraLine,
                          width: isFocusedCell ? 2 : 1,
                        ),
                      ),
                      child: Text(
                        hasDigit ? digits[index] : '',
                        style: const TextStyle(
                          color: kostaraNavy,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
