import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_exception.dart';
import '../models/user_model.dart';
import '../services/error_handler.dart';
import 'core_providers.dart';

enum AuthStatus { initial, checking, unauthenticated, authenticating, authenticated }

class AuthState {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.error,
    this.infoMessage,
  });

  final AuthStatus status;
  final UserModel? user;
  final AppException? error;
  final String? infoMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading =>
      status == AuthStatus.authenticating || status == AuthStatus.checking;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    AppException? error,
    String? infoMessage,
    bool clearError = false,
    bool clearInfo = false,
    bool clearUser = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      error: clearError ? null : (error ?? this.error),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

/// Manages JWT authentication, automatic session restore, password reset, and logout.
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  /// Restores an existing session automatically using tokens stored in
  /// FlutterSecureStorage. Calls `/users/me`, allowing Dio's refresh interceptor
  /// to silently renew an expired access token.
  Future<bool> restoreSession() async {
    state = state.copyWith(status: AuthStatus.checking, clearError: true);
    final repo = ref.read(authRepositoryProvider);
    final localStorage = ref.read(localStorageServiceProvider);

    try {
      if (!localStorage.readRememberSession()) {
        await repo.clearLocalSession();
        state = const AuthState(status: AuthStatus.unauthenticated);
        return false;
      }

      final hasToken = await repo.hasStoredSession();
      if (!hasToken) {
        state = const AuthState(status: AuthStatus.unauthenticated);
        return false;
      }

      final response = await repo.getCurrentUser();
      if (response.data != null) {
        state = AuthState(
          status: AuthStatus.authenticated,
          user: response.data,
        );
        return true;
      }

      await repo.clearLocalSession();
      state = const AuthState(status: AuthStatus.unauthenticated);
      return false;
    } catch (error) {
      final mapped = ErrorHandler.map(error);
      if (mapped.type == AppErrorType.unauthorized) {
        await repo.clearLocalSession();
      }
      state = AuthState(
        status: AuthStatus.unauthenticated,
        error: mapped.type == AppErrorType.network ? mapped : null,
      );
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    bool rememberSession = true,
  }) async {
    if (state.isLoading) return false;
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
      clearInfo: true,
    );
    try {
      final session = await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);
      await ref
          .read(localStorageServiceProvider)
          .saveRememberSession(rememberSession);
      state = AuthState(status: AuthStatus.authenticated, user: session.user);
      return true;
    } catch (error) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: ErrorHandler.map(error),
      );
      return false;
    }
  }

  Future<({bool ok, String? devVerificationToken})> register({
    required String name,
    required String email,
    required String phoneNumber,
    required String password,
    required bool acceptedTerms,
  }) async {
    if (state.isLoading) return (ok: false, devVerificationToken: null);
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
      clearInfo: true,
    );
    try {
      final session = await ref.read(authRepositoryProvider).register(
            name: name,
            email: email,
            phoneNumber: phoneNumber,
            password: password,
            acceptedTerms: acceptedTerms,
          );
      await ref.read(localStorageServiceProvider).saveRememberSession(true);
      state = AuthState(status: AuthStatus.authenticated, user: session.user);
      return (ok: true, devVerificationToken: session.devVerificationToken);
    } catch (error) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: ErrorHandler.map(error),
      );
      return (ok: false, devVerificationToken: null);
    }
  }

  Future<({bool ok, String? message})> verifyEmail({
    required String token,
  }) async {
    if (state.isLoading) return (ok: false, message: null);
    final previousUser = state.user;
    final previousStatus = state.status;
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
      clearInfo: true,
    );
    try {
      final result =
          await ref.read(authRepositoryProvider).verifyEmail(token: token);
      state = AuthState(
        status: result.user != null ? AuthStatus.authenticated : previousStatus,
        user: result.user ?? previousUser,
        infoMessage: result.message,
      );
      return (ok: true, message: result.message);
    } catch (error) {
      final mapped = ErrorHandler.map(error);
      state = state.copyWith(
        status: previousStatus,
        user: previousUser,
        error: mapped,
      );
      return (ok: false, message: mapped.message);
    }
  }

  Future<({bool ok, String? message, String? devVerificationToken})>
      resendEmailVerification({required String email}) async {
    if (state.isLoading) {
      return (ok: false, message: null, devVerificationToken: null);
    }
    final previousUser = state.user;
    final previousStatus = state.status;
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
      clearInfo: true,
    );
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .resendEmailVerification(email: email);
      state = state.copyWith(
        status: previousStatus,
        user: previousUser,
        infoMessage: result.message,
      );
      return (
        ok: true,
        message: result.message,
        devVerificationToken: result.devResetToken,
      );
    } catch (error) {
      final mapped = ErrorHandler.map(error);
      state = state.copyWith(
        status: previousStatus,
        user: previousUser,
        error: mapped,
      );
      return (ok: false, message: mapped.message, devVerificationToken: null);
    }
  }

  Future<({bool ok, String? message, String? devResetToken})>
      requestPasswordReset({required String email}) async {
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
      clearInfo: true,
    );
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .requestPasswordReset(email: email);
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        infoMessage: result.message,
      );
      return (
        ok: true,
        message: result.message,
        devResetToken: result.devResetToken,
      );
    } catch (error) {
      final mapped = ErrorHandler.map(error);
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: mapped,
      );
      return (ok: false, message: mapped.message, devResetToken: null);
    }
  }

  Future<({bool ok, String? message})> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
      clearInfo: true,
    );
    try {
      final message = await ref
          .read(authRepositoryProvider)
          .resetPassword(token: token, newPassword: newPassword);
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        infoMessage: message,
      );
      return (ok: true, message: message);
    } catch (error) {
      final mapped = ErrorHandler.map(error);
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: mapped,
      );
      return (ok: false, message: mapped.message);
    }
  }

  Future<void> refreshUser() async {
    try {
      final resp = await ref.read(authRepositoryProvider).getCurrentUser();
      if (resp.data != null) {
        state = state.copyWith(user: resp.data);
      }
    } catch (_) {
      // Keep existing cached user if offline
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void handleSessionExpired() {
    state = AuthState(
      status: AuthStatus.unauthenticated,
      error: AppException.unauthorized(
        'Your session expired. Please sign in again.',
      ),
    );
  }

  void clearError() {
    state = state.copyWith(clearError: true, clearInfo: true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
