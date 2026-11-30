import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = 'Slotza';
  static const String defaultEmulatorApiUrl = 'http://127.0.0.1:8000';
  static const String defaultWebApiUrl = 'http://127.0.0.1:8000';

  static String get initialApiBaseUrl {
    if (kIsWeb) return defaultWebApiUrl;
    return defaultEmulatorApiUrl;
  }
}
