import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';
import '../repositories/repository_exception.dart';
import 'safe_notifier.dart';

class AuthViewModel extends ChangeNotifier with SafeNotifier {
  final AuthRepository repository;
  AuthViewModel(this.repository);

  bool isLoading = false;
  String? errorMessage;

  Future<void> login(String email, String password) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await repository.signIn(email: email, password: password);
      // Login berhasil -> session terbentuk -> AuthGate (main.dart)
      // otomatis menampilkan HomePage. Tidak perlu Navigator di sini.
    } on RepositoryException catch (e) {
      errorMessage = e.message;
    } finally {
      isLoading = false;
      notifyListeners(); // aman: SafeNotifier mengabaikan jika sudah dibuang
    }
  }

  // Dipakai tombol logout di HomePage
  Future<void> logout() async {
    try {
      await repository.signOut();
    } catch (e) {
      errorMessage = 'Gagal logout $e';
      notifyListeners();
    }
  }
}
