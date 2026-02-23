import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../../../core/storage/secure_storage.dart';

/// Repository provider
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

/// Auth state provider
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

/// Auth status enum
enum AuthStatus {
  checking, // Splash
  authenticated, // Logged in
  unauthenticated, // Logged out
}

enum AuthFlow { login, register }

/// Auth state
class AuthState {
  final AuthStatus status;
  final AuthFlow flow;
  final bool isLoading;
  final String? error;

  const AuthState({
    required this.status,
    this.flow = AuthFlow.login,
    this.isLoading = false,
    this.error,
  });

  factory AuthState.checking() => const AuthState(status: AuthStatus.checking);

  factory AuthState.unauthenticated({AuthFlow flow = AuthFlow.login}) =>
      AuthState(status: AuthStatus.unauthenticated, flow: flow);

  factory AuthState.authenticated() =>
      const AuthState(status: AuthStatus.authenticated);

  AuthState copyWith({
    AuthStatus? status,
    AuthFlow? flow,
    bool? isLoading,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      flow: flow ?? this.flow,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Auth notifier
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(AuthState.checking()) {
    restoreSession(); // 🔥 restore auth on app start
  }
  void showLogin() {
    state = AuthState.unauthenticated(flow: AuthFlow.login);
  }

  void showRegister() {
    state = AuthState.unauthenticated(flow: AuthFlow.register);
  }

  /// Restore auth session from secure storage
  Future<void> restoreSession() async {
    // ⏳ Minimum splash duration
    final splashDelay = Future.delayed(const Duration(seconds: 2));

    // 🔐 Read tokens in parallel
    final accessTokenFuture = SecureStorage.getAccessToken();
    final refreshTokenFuture = SecureStorage.getRefreshToken();

    final accessToken = await accessTokenFuture;
    final refreshToken = await refreshTokenFuture;

    // Ensure splash shows at least 2 seconds
    await splashDelay;

    if (accessToken != null && refreshToken != null) {
      state = AuthState.authenticated();
    } else {
      state = AuthState.unauthenticated();
    }
  }

  /// Login user
  Future<void> login(String email, String password) async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      await _repo.login(email, password);
      state = AuthState.authenticated();
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isLoading: false,
        error: 'Login failed',
      );
    }
  }

  /// Register user
  Future<void> register(String email, String password) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      await _repo.register(email, password);
      await _repo.login(email, password);

      state = AuthState.authenticated(); // 🔥 AuthGate reacts
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Registration failed');
    }
  }

  /// Logout user
  Future<void> logout() async {
    await _repo.logout();
    state = AuthState.unauthenticated();
  }
}
