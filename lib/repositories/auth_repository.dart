import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import '../services/local_storage_service.dart';
import '../constants/app_constants.dart';

abstract class AuthRepository {
  Future<UserModel?> login({required String email, required String password});
  Future<UserModel?> register({required String email, required String password, required String name});
  Future<UserModel?> signInWithGoogle({String? mockEmail});
  Future<void> logout();
  Future<void> forgotPassword({required String email});
  Future<UserModel?> getCurrentUser();
  Future<void> updatePreferences({required String currency, required bool isDarkMode});
}

class FirebaseAuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final LocalStorageService _storageService;

  FirebaseAuthRepositoryImpl(this._firebaseAuth, this._storageService);

  @override
  Future<UserModel?> login({required String email, required String password}) async {
    try {
      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = userCredential.user;
      if (user != null) {
        final userModel = UserModel(
          uid: user.uid,
          email: user.email ?? email,
          displayName: user.displayName ?? email.split('@')[0],
        );
        await _saveUserLocally(userModel);
        return userModel;
      }
    } catch (e) {
      rethrow;
    }
    return null;
  }

  @override
  Future<UserModel?> register({required String email, required String password, required String name}) async {
    try {
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = userCredential.user;
      if (user != null) {
        await user.updateDisplayName(name);
        final userModel = UserModel(
          uid: user.uid,
          email: user.email ?? email,
          displayName: name,
        );
        await _saveUserLocally(userModel);
        return userModel;
      }
    } catch (e) {
      rethrow;
    }
    return null;
  }

  @override
  Future<UserModel?> signInWithGoogle({String? mockEmail}) async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user != null) {
        final userModel = UserModel(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName ?? 'Google User',
        );
        await _saveUserLocally(userModel);
        return userModel;
      }
    } catch (e) {
      rethrow;
    }
    return null;
  }

  @override
  Future<void> logout() async {
    await _firebaseAuth.signOut();
    await _storageService.remove(AppConstants.keyAuthUser);
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final cached = _storageService.getString(AppConstants.keyAuthUser);
    if (cached != null) {
      return UserModel.fromJson(jsonDecode(cached));
    }
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      final model = UserModel(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? '',
      );
      await _saveUserLocally(model);
      return model;
    }
    return null;
  }

  @override
  Future<void> updatePreferences({required String currency, required bool isDarkMode}) async {
    final current = await getCurrentUser();
    if (current != null) {
      final updated = current.copyWith(currency: currency, isDarkMode: isDarkMode);
      await _saveUserLocally(updated);
    }
  }

  Future<void> _saveUserLocally(UserModel user) async {
    await _storageService.setString(AppConstants.keyAuthUser, jsonEncode(user.toJson()));
  }
}

class MockAuthRepositoryImpl implements AuthRepository {
  final LocalStorageService _storageService;
  UserModel? _currentUser;

  MockAuthRepositoryImpl(this._storageService) {
    _loadUser();
  }

  void _loadUser() {
    final cached = _storageService.getString(AppConstants.keyAuthUser);
    if (cached != null) {
      _currentUser = UserModel.fromJson(jsonDecode(cached));
    }
  }

  @override
  Future<UserModel?> login({required String email, required String password}) async {
    await Future.delayed(const Duration(milliseconds: 1000));
    if (email == 'user@smartspend.ai' && password == 'password123') {
      _currentUser = UserModel(
        uid: 'mock_user_123',
        email: email,
        displayName: 'Guest User',
      );
      await _saveUserLocally(_currentUser!);
      return _currentUser;
    } else {
      throw Exception('Invalid email or password. Use: user@smartspend.ai / password123');
    }
  }

  @override
  Future<UserModel?> register({required String email, required String password, required String name}) async {
    await Future.delayed(const Duration(milliseconds: 1200));
    _currentUser = UserModel(
      uid: 'mock_user_${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      displayName: name,
    );
    await _saveUserLocally(_currentUser!);
    return _currentUser;
  }

  @override
  Future<UserModel?> signInWithGoogle({String? mockEmail}) async {
    await Future.delayed(const Duration(milliseconds: 1000));
    final email = mockEmail ?? 'google_user@smartspend.ai';
    final name = email.split('@')[0];
    final formattedName = name.isEmpty 
        ? 'Google Guest' 
        : name[0].toUpperCase() + name.substring(1);
    
    _currentUser = UserModel(
      uid: 'mock_google_user_${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      displayName: formattedName,
    );
    await _saveUserLocally(_currentUser!);
    return _currentUser;
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
    await _storageService.remove(AppConstants.keyAuthUser);
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    await Future.delayed(const Duration(milliseconds: 800));
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    return _currentUser;
  }

  @override
  Future<void> updatePreferences({required String currency, required bool isDarkMode}) async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(currency: currency, isDarkMode: isDarkMode);
      await _saveUserLocally(_currentUser!);
    }
  }

  Future<void> _saveUserLocally(UserModel user) async {
    await _storageService.setString(AppConstants.keyAuthUser, jsonEncode(user.toJson()));
  }
}
