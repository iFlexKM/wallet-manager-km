import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/firebase_auth_service.dart';

class AuthActionState {
  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  const AuthActionState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  AuthActionState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
    bool clearMessages = false,
  }) {
    return AuthActionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearMessages ? null : (successMessage ?? this.successMessage),
    );
  }
}

class AuthController extends StateNotifier<AuthActionState> {
  AuthController() : super(const AuthActionState());

  void clearMessages() {
    state = state.copyWith(clearMessages: true);
  }

  Future<AuthResult<User>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    final result = await FirebaseAuthService.instance.signInWithEmail(
      email: email,
      password: password,
    );
    state = state.copyWith(
      isLoading: false,
      errorMessage: (!result.success && !result.isCancelled) ? result.errorMessage : null,
    );
    return result;
  }

  Future<AuthResult<User>> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    final result = await FirebaseAuthService.instance.signUpWithEmail(
      name: name,
      email: email,
      password: password,
    );
    state = state.copyWith(
      isLoading: false,
      errorMessage: (!result.success && !result.isCancelled) ? result.errorMessage : null,
    );
    return result;
  }

  Future<AuthResult<User>> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    final result = await FirebaseAuthService.instance.signInWithGoogle();
    state = state.copyWith(
      isLoading: false,
      errorMessage: (!result.success && !result.isCancelled) ? result.errorMessage : null,
    );
    return result;
  }

  Future<AuthResult<void>> sendPasswordReset(String email) async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    final result = await FirebaseAuthService.instance.sendPasswordResetEmail(email);
    state = state.copyWith(
      isLoading: false,
      errorMessage: result.success ? null : result.errorMessage,
      successMessage: result.success
          ? 'Password reset email sent to ${email.trim()}. Check your inbox.'
          : null,
    );
    return result;
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    await FirebaseAuthService.instance.signOut();
    state = state.copyWith(isLoading: false);
  }

  Future<AuthResult<void>> deleteFirebaseAccount() async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    final res = await FirebaseAuthService.instance.deleteCurrentAccount();
    state = state.copyWith(
      isLoading: false,
      errorMessage: res.success ? null : res.errorMessage,
    );
    return res;
  }
}

final firebaseUserProvider = StreamProvider<User?>((ref) {
  return FirebaseAuthService.instance.authStateChanges;
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthActionState>((ref) {
  return AuthController();
});
