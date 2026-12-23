import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/storage/secure_token_storage.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';

enum AuthStatus {
  checking,
  authenticated,
  unauthenticated,
  networkError,
}

class AuthSessionState {
  const AuthSessionState._({
    required this.status,
    this.user,
    this.errorMessage,
  });

  const AuthSessionState.checking() : this._(status: AuthStatus.checking);

  const AuthSessionState.authenticated(UserModel user)
      : this._(status: AuthStatus.authenticated, user: user);

  const AuthSessionState.unauthenticated()
      : this._(status: AuthStatus.unauthenticated);

  const AuthSessionState.networkError(String message)
      : this._(status: AuthStatus.networkError, errorMessage: message);

  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;
}

class AuthSessionNotifier extends Notifier<AuthSessionState> {
  StreamSubscription<void>? _expiredSub;

  @override
  AuthSessionState build() {
    _expiredSub?.cancel();
    _expiredSub = ref
        .watch(sessionExpiredControllerProvider)
        .stream
        .listen((_) => _handleForcedLogout());
    ref.onDispose(() => _expiredSub?.cancel());

    Future.microtask(restoreSession);
    return const AuthSessionState.checking();
  }

  Future<void> restoreSession() async {
    state = const AuthSessionState.checking();
    final storage = ref.read(tokenStorageProvider);
    final accessToken = await storage.readAccessToken();
    final refreshToken = await storage.readRefreshToken();

    if ((accessToken == null || accessToken.isEmpty) &&
        (refreshToken == null || refreshToken.isEmpty)) {
      state = const AuthSessionState.unauthenticated();
      return;
    }

    try {
      final user = await ref.read(authRepositoryProvider).fetchMe();
      state = AuthSessionState.authenticated(user);
    } on ApiException catch (err) {
      if (err.code == ApiErrorCode.unauthenticated ||
          err.code == ApiErrorCode.notFound) {
        await storage.clear();
        state = const AuthSessionState.unauthenticated();
      } else {
        state = AuthSessionState.networkError(err.displayMessage);
      }
    } catch (_) {
      state = const AuthSessionState.networkError(
        'Gagal memeriksa sesi. Periksa koneksi Anda.',
      );
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
    await _persistSession(result);
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .register(name: name, email: email, password: password);
    await _persistSession(result);
  }

  Future<void> logout() async {
    final storage = ref.read(tokenStorageProvider);
    final refreshToken = await storage.readRefreshToken();
    try {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await ref.read(authRepositoryProvider).logout(refreshToken: refreshToken);
      }
    } catch (_) {
      // Always clear local session even if server logout request fails.
    }
    await storage.clear();
    await ref.read(appPreferencesProvider).clearAll();
    state = const AuthSessionState.unauthenticated();
  }

  Future<void> _persistSession(AuthResult result) async {
    await ref.read(tokenStorageProvider).saveTokens(
          accessToken: result.accessToken,
          refreshToken: result.refreshToken,
        );
    state = AuthSessionState.authenticated(result.user);
  }

  void updateUser(UserModel user) {
    state = AuthSessionState.authenticated(user);
  }

  void _handleForcedLogout() {
    state = const AuthSessionState.unauthenticated();
  }
}

final authSessionProvider =
    NotifierProvider<AuthSessionNotifier, AuthSessionState>(
  AuthSessionNotifier.new,
);
