import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://done-cw-backend-production.up.railway.app/api/v1',
  );

  static const useFakeBackend = bool.fromEnvironment('USE_FAKE_BACKEND');

  static const requestTimeout = Duration(seconds: 20);
}

final useFakeBackendProvider = Provider<bool>(
  (ref) => AppConfig.useFakeBackend,
);
