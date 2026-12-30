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
const Color kostaraBodyText = Color(0xFF687583);

const int otpResendDelaySeconds = 60;
const int otpLength = 6;
