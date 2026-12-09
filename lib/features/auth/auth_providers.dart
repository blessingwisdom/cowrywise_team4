import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';
import '../../shared/data/api_client.dart';
import '../../shared/data/session_store.dart';
import 'models/auth_session.dart';

/// The signed-in session, or null when signed out.
/// The router sends users to /login whenever this is null.
final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthSession?>(AuthController.new);

class AuthController extends AsyncNotifier<AuthSession?> {
  Future<AuthSession?>? _refreshing;

  /// Client for the public auth endpoints (no token, no retry).
  ApiClient get _publicApi => ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    httpClient: ref.read(httpClientProvider),
  );

  SessionStore get _store => ref.read(sessionStoreProvider);

  @override
  Future<AuthSession?> build() async {
    if (ref.watch(useFakeBackendProvider)) return AuthSession.demo;
    return ref.watch(sessionStoreProvider).read();
  }

  /// Throws [ApiException] on failure (e.g. wrong password → 401).
  Future<void> login({required String email, required String password}) async {
    final json = await _publicApi.post(
      '/auth/login',
      body: {'email': email, 'password': password},
    );
    await _save(AuthSession.fromAuthResponse(json as Map<String, dynamic>));
  }

  /// Throws [ApiException] on failure (e.g. email taken, weak password).
  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final json = await _publicApi.post(
      '/auth/register',
      body: {'full_name': fullName, 'email': email, 'password': password},
    );
    await _save(AuthSession.fromAuthResponse(json as Map<String, dynamic>));
  }

  Future<void> logout() async {
    await _store.clear();
    state = const AsyncData(null);
  }

  /// A token that is valid right now, refreshing first if it's about to
  /// expire. Null when signed out.
  Future<String?> validAccessToken() async {
    final session = state.value;
    if (session == null) return null;
    if (!session.isExpiring) return session.accessToken;
    return (await refresh())?.accessToken;
  }

  /// Exchanges the refresh token for new tokens. Concurrent callers share
  /// one request. Signs the user out if the refresh token is rejected.
  Future<AuthSession?> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<AuthSession?> _refresh() async {
    final session = state.value;
    if (session == null) return null;
    try {
      final json = await _publicApi.post(
        '/auth/refresh',
        body: {'refresh_token': session.refreshToken},
      );
      final next = AuthSession.fromAuthResponse(json as Map<String, dynamic>);
      await _save(next);
      return next;
    } on ApiException catch (e) {
      // A network error keeps the session; a rejected token ends it.
      if (e.statusCode != null) await logout();
      return null;
    }
  }

  Future<void> _save(AuthSession session) async {
    await _store.write(session);
    state = AsyncData(session);
  }
}

/// Authenticated client used by the repository.
final apiClientProvider = Provider<ApiClient>((ref) {
  final auth = ref.read(authControllerProvider.notifier);
  return ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    httpClient: ref.watch(httpClientProvider),
    accessToken: auth.validAccessToken,
    refreshAccessToken: () async => (await auth.refresh())?.accessToken,
  );
});

/// First name for the Today greeting.
final currentUserNameProvider = Provider<String>((ref) {
  final fullName = ref.watch(
    authControllerProvider.select((s) => s.value?.fullName),
  );
  final first = fullName?.trim().split(RegExp(r'\s+')).first ?? '';
  return first.isEmpty ? 'there' : first;
});
