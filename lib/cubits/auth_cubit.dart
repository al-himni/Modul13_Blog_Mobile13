import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/local_database.dart';
import '../models/user.dart';

import '../services/api_service.dart';
import 'auth_state.dart';

// ============================================================
// AUTH CUBIT
// ============================================================

class AuthCubit extends Cubit<AuthState> {
  final ApiService api;

  // State awal: sedang mengecek apakah sudah pernah login
  AuthCubit(this.api) : super(const AuthState(isChecking: true));

  /// Dipanggil saat aplikasi dibuka.
  Future<void> checkLogin() async {
    final token = await api.getToken();

    if (token == null) {
      emit(const AuthState());
      return;
    }

    try {
      final user = await api.getMe();
      emit(AuthState(user: user));
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await api.removeToken();
        emit(AuthState(message: e.message, isError: true));
      } else {
        final session = await LocalDatabase.instance.getSession();
        User? cachedUser;
        try { final raw=session?['user_json'] as String?; if(raw!=null && raw!='{}') cachedUser=User.fromMap(Map<String,dynamic>.from(jsonDecode(raw))); } catch (_) {}
        emit(AuthState(user: cachedUser));
      }
    }
  }

  /// Login.
  Future<bool> login(String email, String password) async {
    emit(const AuthState(isLoading: true));

    try {
      final user = await api.login(email, password);

      emit(
        AuthState(user: user, message: 'Login berhasil. Halo, ${user.name}!'),
      );

      return true;
    } on ApiException catch (e) {
      emit(AuthState(message: e.message, isError: true));
      return false;
    }
  }

  /// Registrasi akun baru.
  Future<bool> register(String name, String email, String password) async {
    emit(const AuthState(isLoading: true));

    try {
      await api.register(name, email, password);

      emit(const AuthState(message: 'Registrasi berhasil, silakan login'));

      return true;
    } on ApiException catch (e) {
      emit(AuthState(message: e.message, isError: true));
      return false;
    }
  }

  /// Logout.
  Future<void> logout() async {
    emit(AuthState(user: state.user, isLoading: true));

    try {
      await api.logout();
    } on ApiException {
      // Token lokal tetap dihapus oleh ApiService.
    }

    emit(const AuthState(message: 'Logout berhasil. Sampai jumpa'));
  }
}
