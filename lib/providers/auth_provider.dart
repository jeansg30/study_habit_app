import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:study_habit_app/services/supabase_service.dart';

/// Gestiona la sesión del usuario con Supabase Auth.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service, {bool listenToAuth = true}) {
    if (listenToAuth) {
      _user = _service.currentUser;
      _authSubscription = _service.authStateChanges.listen((event) {
        _user = event.session?.user;
        notifyListeners();
      });
    }
  }

  final SupabaseService _service;
  StreamSubscription<AuthState>? _authSubscription;

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  String? _infoMessage;

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    try {
      final response = await _service.signInWithEmail(
        email: email,
        password: password,
      );
      _user = response.user;
      _setBusy(false);
      return response.session != null;
    } on AuthException catch (e) {
      _errorMessage = _mapAuthError(e.message);
      _setBusy(false);
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo iniciar sesión. Revisa tu conexión.';
      _setBusy(false);
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    try {
      final response = await _service.signUpWithEmail(
        email: email,
        password: password,
      );
      _user = response.session?.user;
      if (response.session == null) {
        _infoMessage =
            'Cuenta creada. Revisa tu correo para confirmar tu cuenta antes de entrar.';
      }
      _setBusy(false);
      return true;
    } on AuthException catch (e) {
      _errorMessage = _mapAuthError(e.message);
      _setBusy(false);
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo completar el registro. Intenta de nuevo.';
      _setBusy(false);
      return false;
    }
  }

  Future<void> signOut() async {
    _setBusy(true);
    try {
      await _service.signOut();
      _user = null;
    } finally {
      _setBusy(false);
    }
  }

  void clearMessages() {
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _isLoading = value;
    if (value) {
      _errorMessage = null;
      _infoMessage = null;
    }
    notifyListeners();
  }

  String _mapAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Correo o contraseña incorrectos.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Debes confirmar tu correo antes de iniciar sesión.';
    }
    if (lower.contains('user already registered')) {
      return 'Este correo ya está registrado. Intenta iniciar sesión.';
    }
    if (lower.contains('password should be at least')) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    return message;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
