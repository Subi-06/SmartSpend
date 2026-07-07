import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import 'app_providers.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<UserModel?>>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return AuthNotifier(repo);
});

class AuthNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  final _repository;

  AuthNotifier(this._repository) : super(const AsyncValue.data(null)) {
    checkCurrentUser();
  }

  Future<void> checkCurrentUser() async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.getCurrentUser();
      state = AsyncValue.data(user);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.login(email: email, password: password);
      state = AsyncValue.data(user);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack..toString());
    }
  }

  Future<void> register(String email, String password, String name) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.register(email: email, password: password, name: name);
      state = AsyncValue.data(user);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> logout() async {
    state = const AsyncValue.loading();
    try {
      await _repository.logout();
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _repository.forgotPassword(email: email);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updatePreferences(String currency, bool isDarkMode) async {
    if (state.value != null) {
      try {
        await _repository.updatePreferences(currency: currency, isDarkMode: isDarkMode);
        state = AsyncValue.data(state.value!.copyWith(currency: currency, isDarkMode: isDarkMode));
      } catch (e) {
        rethrow;
      }
    }
  }

  Future<void> signInWithGoogle({String? mockEmail}) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.signInWithGoogle(mockEmail: mockEmail);
      state = AsyncValue.data(user);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}
